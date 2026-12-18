class_name ImpIA
extends RefCounted
## Bucle físico del Imp: cooldown, stun, flotación sinusoidal y comportamiento por estado.

var i: ImpMagico


func _init(dueno: ImpMagico) -> void:
	i = dueno


func procesar(delta: float) -> void:
	if i.estado_actual == ImpMagico.Estado.MUERTO:
		return
	if i.timer_cooldown > 0.0:
		i.timer_cooldown -= delta
	# Stun: parálisis temporal completa
	if i.estado_actual == ImpMagico.Estado.STUNNED:
		i.velocity = i.velocity.move_toward(Vector2.ZERO, i.friccion * 3.0 * delta)
		i.move_and_slide()
		return
	i.tiempo_flotacion += delta
	var oscilacion_y := sin(i.tiempo_flotacion * i.frecuencia_flotacion) * i.amplitud_flotacion
	match i.estado_actual:
		ImpMagico.Estado.IDLE:
			_idle(delta, oscilacion_y)
		ImpMagico.Estado.PATRULLA:
			_patrulla(delta, oscilacion_y)
		ImpMagico.Estado.PERSECUCION:
			i.persecucion.procesar(delta, oscilacion_y)
		ImpMagico.Estado.ATAQUE:
			_ataque(delta, oscilacion_y)
		ImpMagico.Estado.HERIDO:
			_herido(delta)
	i.move_and_slide()
	i.animacion.actualizar_orientacion()


func _idle(delta: float, oscilacion_y: float) -> void:
	var vel_objetivo := Vector2(0.0, oscilacion_y * 1.5)
	i.velocity = i.velocity.move_toward(vel_objetivo, i.friccion * delta)
	i.animacion.reproducir("idle")


func _patrulla(delta: float, oscilacion_y: float) -> void:
	var vel_objetivo := Vector2(i.direccion_mirada * i.velocidad_vuelo, oscilacion_y * 1.8)
	i.velocity = i.velocity.move_toward(vel_objetivo, i.aceleracion * delta)
	# Si choca con una pared en el aire, da la vuelta
	if i.is_on_wall():
		i.direccion_mirada *= -1.0
	i.animacion.reproducir("run")


## Flota suavemente mientras prepara o lanza el hechizo.
func _ataque(delta: float, oscilacion_y: float) -> void:
	i.velocity = i.velocity.move_toward(Vector2(0.0, oscilacion_y * 0.8), i.friccion * delta)


## Desaceleración suave del retroceso aéreo.
func _herido(delta: float) -> void:
	i.velocity = i.velocity.move_toward(Vector2.ZERO, i.friccion * 1.8 * delta)
