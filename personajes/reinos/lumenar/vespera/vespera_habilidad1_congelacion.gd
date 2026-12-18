class_name VesperaHabilidad1Congelacion
extends RefCounted
## Congela o libera un proyectil individual (físicas, colisión, tinte, animación, partículas).


static func congelar(proyectil: Node) -> void:
	if not is_instance_valid(proyectil):
		return
	# Pausar el procesamiento de físicas (detiene el movimiento)
	proyectil.set_physics_process(false)

	# Desactivar colisiones para que no dañe mientras está congelado
	if proyectil is Area2D:
		proyectil.set_deferred("monitoring", false)

	# Tinte violeta-azulado de "congelado en el tiempo"
	if "modulate" in proyectil:
		proyectil.set_meta("_modulate_pre_congelar", proyectil.modulate)
		proyectil.modulate = Color(0.6, 0.5, 1.0, 0.85)

	var anim_sprite = proyectil.get_node_or_null("AnimatedSprite2D")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.pause()

	var sprite_orbe = proyectil.get_node_or_null("SpriteOrbe")
	if sprite_orbe and "modulate" in sprite_orbe:
		sprite_orbe.set_meta("_modulate_pre_congelar", sprite_orbe.modulate)
		sprite_orbe.modulate = Color(0.6, 0.5, 1.0, 0.85)

	var particulas = proyectil.get_node_or_null("Particulas")
	if particulas and particulas is CPUParticles2D:
		particulas.emitting = false


static func descongelar(proyectil: Node) -> void:
	if not is_instance_valid(proyectil):
		return

	proyectil.set_physics_process(true)

	if proyectil is Area2D:
		proyectil.set_deferred("monitoring", true)

	if "modulate" in proyectil and proyectil.has_meta("_modulate_pre_congelar"):
		proyectil.modulate = proyectil.get_meta("_modulate_pre_congelar")
		proyectil.remove_meta("_modulate_pre_congelar")

	var anim_sprite = proyectil.get_node_or_null("AnimatedSprite2D")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.play()

	var sprite_orbe = proyectil.get_node_or_null("SpriteOrbe")
	if sprite_orbe and "modulate" in sprite_orbe and sprite_orbe.has_meta("_modulate_pre_congelar"):
		sprite_orbe.modulate = sprite_orbe.get_meta("_modulate_pre_congelar")
		sprite_orbe.remove_meta("_modulate_pre_congelar")

	var particulas = proyectil.get_node_or_null("Particulas")
	if particulas and particulas is CPUParticles2D:
		particulas.emitting = true
