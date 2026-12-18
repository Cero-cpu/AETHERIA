class_name ImpMuerte
extends RefCounted
## Muerte del Imp: apaga colisiones, reproduce "dead" si existe y se desvanece.

var i: ImpMagico


func _init(dueno: ImpMagico) -> void:
	i = dueno


func morir() -> void:
	i.estado_actual = ImpMagico.Estado.MUERTO
	Juice.muerte_enemigo(i)
	i.enemigo_muerto.emit()
	i.velocity = Vector2.ZERO
	if i.animated_sprite:
		i.animated_sprite.modulate = Color.WHITE
	i.set_collision_layer_value(1, false)
	i.set_collision_layer_value(3, false)
	i.set_collision_mask_value(1, false)
	for area in [i.hitbox, i.hurtbox]:
		if area:
			area.set_deferred("monitoring", false)
			area.set_deferred("monitorable", false)
	var sprite := i.animated_sprite
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("dead"):
		_morir_animado(sprite)
	elif sprite:
		var tween := i.create_tween().set_parallel(true)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
		tween.tween_property(sprite, "scale", sprite.scale * 0.6, 0.4)
		tween.finished.connect(i.queue_free)
	else:
		i.queue_free()


func _morir_animado(sprite: AnimatedSprite2D) -> void:
	sprite.play("dead")
	var duracion := 0.7
	var vel := sprite.sprite_frames.get_animation_speed("dead")
	var cuadros := sprite.sprite_frames.get_frame_count("dead")
	if vel > 0.0 and cuadros > 0:
		duracion = float(cuadros) / vel
	if i.get_tree():
		i.get_tree().create_timer(duracion, false).timeout.connect(_desvanecer)
	else:
		i.queue_free()


func _desvanecer() -> void:
	if not is_instance_valid(i):
		return
	if not is_instance_valid(i.animated_sprite):
		i.queue_free()
		return
	var tween := i.create_tween().set_parallel(true)
	tween.tween_property(i.animated_sprite, "modulate:a", 0.0, 0.35)
	tween.tween_property(i.animated_sprite, "scale", i.animated_sprite.scale * 0.75, 0.35)
	tween.chain().tween_callback(i.queue_free)
