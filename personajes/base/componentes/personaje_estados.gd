class_name PersonajeEstados
extends RefCounted
## Pasos de física para los estados especiales: muerto y entrada bloqueada (diálogo/cinemática).

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


## Muerto: solo gravedad y fricción residual.
func procesar_muerto(delta: float) -> void:
	if not p.is_on_floor():
		p.velocity.y += p.fall_gravity * delta
		p.velocity.y = minf(p.velocity.y, p.max_fall_speed)
	p.velocity.x = move_toward(p.velocity.x, 0.0, p.get_deceleration() * delta)
	p.move_and_slide()


func procesar_bloqueado(delta: float) -> void:
	p._frame_bloqueo = Engine.get_physics_frames()
	p.jump_buffer_timer = 0.0
	p._buffer_acciones.clear()
	p._knockback_t = 0.0
	p._clic_ataque = false
	p.mecanicas.cancelar_todas()
	if p.is_taunting:
		p.cancelar_taunt()
	p.movimiento.gravedad_basica(delta)
	var dir_f := p.direccion_forzada if p.entrada_bloqueada else 0.0
	p.velocity.x = move_toward(p.velocity.x, dir_f * p.max_speed * 0.45, p.get_deceleration() * delta)
	if not is_zero_approx(dir_f):
		p.facing_direction = signf(dir_f)
		if p.animated_sprite:
			p.animated_sprite.flip_h = dir_f < 0.0
	_animar_bloqueado(dir_f)
	p.move_and_slide()


func _animar_bloqueado(dir_f: float) -> void:
	if not p.is_on_floor():
		if not p.play_anim_if_exists("fall"):
			p.play_anim_if_exists("jump")
	elif not is_zero_approx(dir_f):
		# En cinemáticas se camina ("caminar"); en el gameplay "walk" es la carrera
		if p.animated_sprite:
			p.animated_sprite.speed_scale = 1.0
		if not p.play_anim_if_exists("caminar") and not p.play_anim_if_exists("walk"):
			p.play_anim_if_exists("run")
	else:
		p.play_anim_if_exists("idle")
