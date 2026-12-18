class_name VeloEfectos
extends VeloModulo
## Efectos del Guardián: pulso de energía, rugido, destello, sacudida de cámara y chispas de inmunidad.


func energia_pulso(k: float) -> void:
	var base := j._energia
	var tw := j.create_tween()
	tw.tween_property(j, "_energia", base + k, 0.4)
	tw.tween_interval(0.9)
	tw.tween_property(j, "_energia", base, 0.5)


func rugido(dur: float) -> void:
	Audio.sfx("jefe_rugido")
	j.anim.cargar(dur * 0.6)
	sacudir(6.0, dur)
	flash(0.8)
	var tw := j.create_tween()
	tw.tween_property(j, "_energia", j._energia + 0.9, dur * 0.5)
	tw.tween_property(j, "_energia", j._energia + (0.0 if j.fase < 3 else 0.5), dur * 0.5)
	await j.get_tree().create_timer(dur, false).timeout
	if vivo():
		j.anim.soltar(0.4)


func flash(k: float) -> void:
	for m in j._mats:
		m.set_shader_parameter("destello", k)
		var tw := j.create_tween()
		tw.tween_property(m, "shader_parameter/destello", 0.0, 0.25)
	if j._sprite:
		var b := 1.0 + k * 1.5
		j._sprite.self_modulate = Color(b, b, b)
		j.create_tween().tween_property(j._sprite, "self_modulate", Color.WHITE, 0.25)


func sacudir(inten: float, dur: float) -> void:
	EfectosCine.sacudir(j.get_viewport().get_camera_2d(), inten, dur)


func on_hurtbox(a: Area2D) -> void:
	# el cuerpo es inmune: el proyectil arcano se disipa en chispas plateadas
	if a.owner is PersonajeBase or not ("dano" in a) or a.has_meta("consumido"):
		return
	a.set_meta("consumido", true)
	chispas_inmune(a.global_position)
	flash(0.15)
	if a.has_method("_destruir"):
		a.call("_destruir")
	else:
		a.queue_free()


func chispas_inmune(pos: Vector2) -> void:
	var c := CPUParticles2D.new()
	c.one_shot = true
	c.emitting = true
	c.amount = 12
	c.lifetime = 0.4
	c.explosiveness = 1.0
	c.direction = Vector2(-j._lado, -0.4)
	c.spread = 70.0
	c.initial_velocity_min = 40.0
	c.initial_velocity_max = 110.0
	c.gravity = Vector2(0, 200)
	c.scale_amount_min = 1.0
	c.scale_amount_max = 2.0
	c.color = VeloConst.PLATA
	c.z_index = 6
	j.add_child(c)
	c.global_position = pos
	j.get_tree().create_timer(0.8, false).timeout.connect(c.queue_free)
