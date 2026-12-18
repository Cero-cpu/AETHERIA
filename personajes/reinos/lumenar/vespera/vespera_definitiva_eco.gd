class_name VesperaDefinitivaEco
extends RefCounted
## Estela de ecos arcanos (fantasmas del sprite que se desvanecen hacia arriba).

var m: MecanicaDefinitivaVespera


func _init(mecanica: MecanicaDefinitivaVespera) -> void:
	m = mecanica


func generar(progreso: float) -> void:
	var p = m.personaje
	if not p or not p.animated_sprite:
		return

	var sprite: AnimatedSprite2D = p.animated_sprite
	if not sprite.sprite_frames or not sprite.sprite_frames.has_animation(sprite.animation):
		return

	var tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if not tex:
		return

	var eco = Sprite2D.new()
	eco.texture = tex
	eco.global_position = sprite.global_position + Vector2(randf_range(-2.0, 2.0), randf_range(-3.0, 1.0))
	eco.global_rotation = sprite.global_rotation
	eco.global_scale = sprite.global_scale * (1.0 + progreso * 0.05)
	eco.flip_h = sprite.flip_h
	eco.flip_v = sprite.flip_v
	eco.offset = sprite.offset
	eco.centered = sprite.centered
	eco.modulate = Color(0.6, 0.15, 0.9, 0.4)

	var parent = p.get_parent()
	if parent:
		parent.add_child(eco)
	else:
		p.add_child(eco)

	var tween = eco.create_tween().set_parallel(true)
	tween.tween_property(eco, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(eco, "position:y", eco.position.y - 6.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(eco.queue_free)
