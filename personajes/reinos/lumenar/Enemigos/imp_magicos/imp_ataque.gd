class_name ImpAtaque
extends RefCounted
## Ataque a distancia del Imp: anticipación telegrafiada, proyectil mágico y recuperación.

const ProyectilEscena = preload("res://personajes/reinos/lumenar/Enemigos/imp_magicos/proyectil_imp.tscn")

var i: ImpMagico


func _init(dueno: ImpMagico) -> void:
	i = dueno


func iniciar() -> void:
	if i.esta_atacando or i.estado_actual == ImpMagico.Estado.HERIDO or i.estado_actual == ImpMagico.Estado.MUERTO:
		return
	i.esta_atacando = true
	i.estado_actual = ImpMagico.Estado.ATAQUE
	i.timer_cooldown = i.cooldown_ataque
	if is_instance_valid(i.objetivo_jugador):
		i.direccion_mirada = signf(i.objetivo_jugador.global_position.x - i.global_position.x)
		if i.direccion_mirada == 0.0:
			i.direccion_mirada = 1.0
	i.animacion.reproducir("attack")
	if i.get_tree():
		i.get_tree().create_timer(i.tiempo_anticipacion, false).timeout.connect(_soltar)


## Tras la anticipación: dispara y espera la recuperación.
func _soltar() -> void:
	if not is_instance_valid(i):
		return
	if i.estado_actual == ImpMagico.Estado.ATAQUE and not i.esta_stunned():
		disparar()
		i.get_tree().create_timer(i.tiempo_recuperacion, false).timeout.connect(_recuperado)


func _recuperado() -> void:
	if not is_instance_valid(i):
		return
	i.esta_atacando = false
	if i.estado_actual == ImpMagico.Estado.ATAQUE:
		i.estado_actual = ImpMagico.Estado.PERSECUCION if i.objetivo_jugador else ImpMagico.Estado.IDLE


func disparar() -> void:
	if not ProyectilEscena:
		return
	var proyectil = ProyectilEscena.instantiate()
	var spawn_pos := i.punto_disparo.global_position if i.punto_disparo else i.global_position
	proyectil.global_position = spawn_pos
	# Hacia el torso del jugador, o hacia adelante si no hay objetivo
	var dir_disparo := Vector2(i.direccion_mirada, 0.0)
	if is_instance_valid(i.objetivo_jugador):
		var pos_objetivo: Vector2 = i.objetivo_jugador.global_position + Vector2(0.0, -10.0)
		dir_disparo = (pos_objetivo - spawn_pos).normalized()
	proyectil.direccion = dir_disparo
	var contenedor := i.get_parent()
	if contenedor:
		contenedor.add_child(proyectil)
	else:
		i.get_tree().current_scene.add_child(proyectil)
