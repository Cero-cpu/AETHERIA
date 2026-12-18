class_name VesperaAtaqueAnim
extends RefCounted
## Reproduce la animación del ataque básico de Vespera (con fallback "ataquebasico").


## Devuelve la duración en segundos (ya ajustada a la velocidad).
static func reproducir(personaje: Node, primero: bool, velocidad: float) -> float:
	var anim := "ataquebasico1" if primero else "ataquebasico2"
	var sprite: AnimatedSprite2D = personaje.animated_sprite
	if sprite and sprite.sprite_frames and not sprite.sprite_frames.has_animation(anim):
		anim = "ataquebasico"
	personaje.is_attacking = true
	if personaje.has_method("reproducir_sonido_ataque"):
		personaje.reproducir_sonido_ataque()
	var duracion: float = personaje.play_action_anim(anim) / velocidad
	if sprite:
		sprite.speed_scale = velocidad
	return duracion
