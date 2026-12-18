class_name PersonajeFisica
extends RefCounted
## Parámetros de salto, gravedad, salto/coyote/buffer y corner correction del PersonajeBase.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func calcular_parametros() -> void:
	p.jump_gravity = (2.0 * p.jump_height) / (p.jump_time_to_peak * p.jump_time_to_peak)
	p.fall_gravity = (2.0 * p.jump_height) / (p.jump_time_to_descent * p.jump_time_to_descent)
	p.jump_velocity = -_velocidad_salto_exacta()


## Simula el salto fotograma a fotograma y ajusta (bisección) la velocidad inicial para que el pico sea EXACTAMENTE jump_height.
func _velocidad_salto_exacta() -> float:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var bajo := 0.0
	var alto := 4.0 * p.jump_height / p.jump_time_to_peak
	for _i in 40:
		var v0 := (bajo + alto) * 0.5
		if _altura_pico_simulada(v0, dt) < p.jump_height:
			bajo = v0
		else:
			alto = v0
	return (bajo + alto) * 0.5


func _altura_pico_simulada(v0: float, dt: float) -> float:
	var v := v0   # positivo = hacia arriba
	var y := 0.0
	var pico := 0.0
	for _i in 600:
		y += v * dt
		pico = maxf(pico, y)
		var g := p.jump_gravity
		if absf(v) < p.apex_umbral:
			g *= p.apex_gravity_multiplier
		v -= g * dt
		if v <= 0.0:
			break
	return pico


func perform_jump() -> void:
	if p.is_taunting:
		p.cancelar_taunt()
	p.tiempo_inactividad = 0.0
	p.taunt_ejecutado = false
	p.velocity.y = p.jump_velocity
	p._salto_cortable = true
	p.accion_ejecutada.emit("salto")
	var is_double_jump := (p.jumps_left < p.max_jumps - 1)
	p.jumps_left -= 1
	p.jump_buffer_timer = 0.0
	p.reproducir_sonido_salto()
	if p.is_action_busy():
		return
	if is_double_jump:
		if not p.play_anim_if_exists("dublejump"):
			if not p.play_anim_if_exists("doublejump"):
				p.play_anim_if_exists("jump")
	else:
		p.play_anim_if_exists("jump")
	var spr := p.animated_sprite
	if spr and spr.animation in ["jump", "dublejump", "doublejump"]:
		spr.set_frame_and_progress(0, 0.0)


## Corner correction: si la cabeza choca por pocos píxeles con una esquina al saltar, empuja al costado.
func corregir_esquina(delta: float) -> void:
	if p.velocity.y >= 0.0 or p.is_on_floor() or p.corner_correction_px <= 0.0:
		return
	var avance := Vector2(0.0, p.velocity.y * delta)
	if not p.test_move(p.global_transform, avance):
		return
	var d := 1.0
	while d <= p.corner_correction_px:
		for lado in [-1.0, 1.0]:
			var t := p.global_transform
			t.origin.x += d * lado
			if not p.test_move(t, avance):
				p.global_position.x += d * lado
				return
		d += 1.0
