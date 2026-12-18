class_name GoblinMovimiento
extends RefCounted
## Patrulla, persecución y retroceso del Goblin, con detección de abismos y paredes.

## Anti-atasco en persecución: si una pared/abismo le cierra el paso más de TIEMPO_BLOQUEO_MAX s deja de
## perseguir (T_IGNORAR s) y patrulla en lugar de quedarse empujando contra el obstáculo.
const TIEMPO_BLOQUEO_MAX := 0.8
const T_IGNORAR := 3.0

var g: Goblin
var _t_bloqueo: float = 0.0
var _t_ignorar: float = 0.0


func _init(dueno: Goblin) -> void:
	g = dueno


func patrulla(delta: float) -> void:
	if _t_ignorar > 0.0:
		_t_ignorar -= delta
	elif g.objetivo_jugador and is_instance_valid(g.objetivo_jugador) and not g.esta_parado:
		g.estado_actual = Goblin.Estado.PERSECUCION   # el jugador sigue en rango y ya pasó el castigo
		_t_bloqueo = 0.0
		return
	if g.esta_parado:
		g.velocity.x = move_toward(g.velocity.x, 0.0, g.friccion * delta)
		g.timer_espera -= delta
		if g.timer_espera <= 0.0:
			g.esta_parado = false
			g.direccion_movimiento *= -1.0
			actualizar_raycasts()
		return
	var hay_suelo := g.detector_suelo.is_colliding() if g.detector_suelo else true
	var hay_pared := g.detector_pared.is_colliding() if g.detector_pared else false
	if not hay_suelo or hay_pared:
		g.esta_parado = true
		g.timer_espera = g.tiempo_espera_giro
		return
	g.velocity.x = move_toward(g.velocity.x, g.direccion_movimiento * g.velocidad_patrulla, g.aceleracion * delta)


func persecucion(delta: float) -> void:
	if not is_instance_valid(g.objetivo_jugador):
		g.estado_actual = Goblin.Estado.PATRULLA
		return
	var diff_x: float = g.objetivo_jugador.global_position.x - g.global_position.x
	var diff_y: float = g.objetivo_jugador.global_position.y - g.global_position.y
	if absf(diff_x) <= g.rango_ataque and absf(diff_y) < 40.0 and g.ataque.t_cooldown <= 0.0 and g.is_on_floor():
		g.ataque.iniciar(signf(diff_x) if diff_x != 0.0 else g.direccion_movimiento)
		return
	if absf(diff_x) > 12.0:
		g.direccion_movimiento = signf(diff_x)
		actualizar_raycasts()
	# No caerse de plataformas durante la persecución
	var hay_suelo := g.detector_suelo.is_colliding() if g.detector_suelo else true
	var hay_pared := (g.detector_pared.is_colliding() if g.detector_pared else false) or g.is_on_wall()
	var vel_objetivo := (g.direccion_movimiento * g.velocidad_persecucion) if hay_suelo else 0.0
	g.velocity.x = move_toward(g.velocity.x, vel_objetivo, g.aceleracion * delta)
	# Bloqueado (pared o abismo) y el jugador no está al alcance: se rinde un rato y patrulla
	if (hay_pared or not hay_suelo) and absf(diff_x) > 40.0:
		_t_bloqueo += delta
		if _t_bloqueo >= TIEMPO_BLOQUEO_MAX:
			_t_bloqueo = 0.0
			_t_ignorar = T_IGNORAR
			g.estado_actual = Goblin.Estado.PATRULLA
			g.direccion_movimiento *= -1.0
			actualizar_raycasts()
	else:
		_t_bloqueo = 0.0


## Fricción de aire/suelo tras recibir un golpe.
func herido(delta: float) -> void:
	var friccion_knockback := g.friccion * 0.75 if not g.is_on_floor() else g.friccion * 1.5
	g.velocity.x = move_toward(g.velocity.x, 0.0, friccion_knockback * delta)


func actualizar_raycasts() -> void:
	if g.detector_suelo:
		g.detector_suelo.position.x = absf(g.detector_suelo.position.x) * g.direccion_movimiento
	if g.detector_pared:
		g.detector_pared.target_position.x = absf(g.detector_pared.target_position.x) * g.direccion_movimiento
	# Sin esto el raycast devuelve el resultado del frame anterior y el goblin vuelve a girar hacia la pared
	if g.detector_suelo:
		g.detector_suelo.force_raycast_update()
	if g.detector_pared:
		g.detector_pared.force_raycast_update()
