class_name PersonajeMovimiento
extends RefCounted
## Pasos de movimiento del ciclo de física: suelo/coyote, buffer de salto, gravedad, salto y horizontal.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func gravedad_basica(delta: float) -> void:
	if not p.is_on_floor():
		var g := p.jump_gravity if p.velocity.y < 0.0 else p.fall_gravity
		p.velocity.y += g * delta
		p.velocity.y = minf(p.velocity.y, p.max_fall_speed)


func pulso_salto() -> bool:
	return p.is_action_just_pressed_safe("salto") or p.is_action_just_pressed_safe("ui_accept")


func suelo_y_coyote(delta: float) -> void:
	if p.is_on_floor():
		p.coyote_timer = p.coyote_time
		p.jumps_left = p.max_jumps
	else:
		p.coyote_timer -= delta
		if p.coyote_timer <= 0.0 and p.jumps_left == p.max_jumps:
			p.jumps_left = p.max_jumps - 1


func buffer_salto(delta: float) -> void:
	if pulso_salto():
		p.jump_buffer_timer = p.jump_buffer_time
	else:
		p.jump_buffer_timer -= delta


func gravedad(delta: float) -> void:
	if p.is_on_floor():
		return
	var g := p.jump_gravity if p.velocity.y < 0.0 else p.fall_gravity
	if absf(p.velocity.y) < p.apex_umbral:
		g *= p.apex_gravity_multiplier
	if p.velocity.y > 0.0:
		g *= p.get_multiplicador_caida()
	p.velocity.y += g * delta
	p.velocity.y = minf(p.velocity.y, p.get_velocidad_caida_max())


func salto() -> void:
	if p.jump_buffer_timer > 0.0:
		if p.coyote_timer > 0.0:
			p.perform_jump()
			p.coyote_timer = 0.0
		elif p.jumps_left > 0:
			p.perform_jump()


## Soltar el botón corta la subida (también si se soltó durante un dash o antes de empezar el salto).
func salto_variable() -> void:
	if not p._salto_cortable:
		return
	if p.velocity.y >= 0.0:
		p._salto_cortable = false
	elif not ((InputMap.has_action("salto") and Input.is_action_pressed("salto")) or Input.is_action_pressed("ui_accept")):
		p.velocity.y *= p.variable_jump_multiplier
		p._salto_cortable = false


func horizontal(delta: float, direction: float) -> void:
	var accel := p.get_acceleration()
	var decel := p.get_deceleration()
	var bloqueado := false
	for comp in p.componentes_mecanicas:
		if comp.esta_activa() and comp.bloquea_movimiento():
			bloqueado = true
			break
	if direction != 0.0:
		p.facing_direction = sign(direction)
		if p.animated_sprite:
			p.animated_sprite.flip_h = (direction < 0.0)
	if p._knockback_t > 0.0:
		p._knockback_t -= delta
		p.velocity.x = move_toward(p.velocity.x, 0.0, decel * 0.15 * delta)
	elif bloqueado:
		p.velocity.x = move_toward(p.velocity.x, 0.0, decel * delta)
	elif direction != 0.0:
		p.velocity.x = move_toward(p.velocity.x, direction * p.get_velocidad_maxima(), accel * delta)
	else:
		p.velocity.x = move_toward(p.velocity.x, 0.0, decel * delta)
