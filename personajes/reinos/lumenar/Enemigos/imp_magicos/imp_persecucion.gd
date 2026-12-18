class_name ImpPersecucion
extends RefCounted
## Persecución aérea: el Imp se coloca por encima del jugador a distancia de combate y dispara.

var i: ImpMagico


func _init(dueno: ImpMagico) -> void:
	i = dueno


func procesar(delta: float, oscilacion_y: float) -> void:
	if not is_instance_valid(i.objetivo_jugador):
		i.objetivo_jugador = null
		i.estado_actual = ImpMagico.Estado.IDLE
		return
	# Mirar siempre hacia el jugador
	var diff := i.objetivo_jugador.global_position - i.global_position
	if absf(diff.x) > 6.0:
		i.direccion_mirada = signf(diff.x)
	# Posición táctica: distancia horizontal de combate y por encima del jugador
	var pos_deseada := i.objetivo_jugador.global_position
	pos_deseada.y += i.altura_preferida_jugador
	pos_deseada.x -= i.direccion_mirada * i.distancia_combate
	var vector_a_pos := pos_deseada - i.global_position
	var dist := vector_a_pos.length()
	# En rango óptimo de disparo y con el cooldown terminado: ataca
	if dist < 160.0 and i.timer_cooldown <= 0.0 and not i.esta_atacando:
		i.ataque.iniciar()
		return
	var dir_normalizada := vector_a_pos.normalized() if dist > 10.0 else Vector2.ZERO
	var vel_deseada := dir_normalizada * i.velocidad_persecucion
	vel_deseada.y += oscilacion_y * 1.2
	i.velocity = i.velocity.move_toward(vel_deseada, i.aceleracion * delta)
	i.animacion.reproducir("run" if i.velocity.length() > 20.0 else "idle")
