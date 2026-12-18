class_name PersonajeTaunt
extends RefCounted
## Taunt por inactividad prolongada (idle).

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func procesar_inactividad(delta: float, input_direccion: float) -> void:
	if p.is_dead or p.is_action_busy():
		p.tiempo_inactividad = 0.0
		return
	var en_idle := p.is_on_floor() and is_zero_approx(input_direccion) and absf(p.velocity.x) < 5.0
	if en_idle:
		p.tiempo_inactividad += delta
		if p.tiempo_inactividad >= p.tiempo_para_taunt and not p.taunt_ejecutado and not p.is_taunting:
			ejecutar()
	else:
		p.tiempo_inactividad = 0.0
		p.taunt_ejecutado = false
		if p.is_taunting:
			cancelar()


func ejecutar() -> void:
	if p.is_action_busy() or p.is_dead or not p.is_on_floor():
		return
	p.is_taunting = true
	p.taunt_ejecutado = true
	p.reproducir_sonido_taunt()
	p.taunt_iniciado.emit()
	var reproducida := false
	if p.animated_sprite and p.animated_sprite.sprite_frames:
		var frames := p.animated_sprite.sprite_frames
		if frames.has_animation(p.anim_taunt):
			p.play_action_anim(p.anim_taunt)
			reproducida = true
		else:
			for fallback in p.anim_taunt_fallbacks:
				if frames.has_animation(fallback):
					p.play_action_anim(fallback)
					reproducida = true
					break
	# Si no existe animación visual de taunt, mantener el estado durante 1.5s
	if not reproducida:
		var tree := p.get_tree()
		if tree:
			tree.create_timer(1.5, false).timeout.connect(func():
				if p.is_taunting:
					finalizar()
			)


func cancelar() -> void:
	if not p.is_taunting:
		return
	p.is_taunting = false
	p.tiempo_inactividad = 0.0
	p.taunt_finalizado.emit()
	_volver_a_idle()


func finalizar() -> void:
	if not p.is_taunting:
		return
	p.is_taunting = false
	p.taunt_finalizado.emit()
	_volver_a_idle()


func _volver_a_idle() -> void:
	if p.is_on_floor() and not p.is_action_busy() and not p.is_dead:
		p.play_anim_if_exists("idle")
