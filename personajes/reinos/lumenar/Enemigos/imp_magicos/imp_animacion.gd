class_name ImpAnimacion
extends RefCounted
## Orientación del sprite/punto de disparo y reproducción segura de animaciones del Imp.

var i: ImpMagico


func _init(dueno: ImpMagico) -> void:
	i = dueno


func actualizar_orientacion() -> void:
	if i.animated_sprite and i.direccion_mirada != 0.0:
		i.animated_sprite.flip_h = i.direccion_mirada < 0.0
	if i.punto_disparo:
		i.punto_disparo.position.x = absf(i.punto_disparo.position.x) * i.direccion_mirada


## Reproduce `nombre`; si no existe cae a "idle".
func reproducir(nombre: String) -> void:
	var sprite := i.animated_sprite
	if not sprite or not sprite.sprite_frames:
		return
	if sprite.sprite_frames.has_animation(nombre):
		if sprite.animation != nombre or not sprite.is_playing():
			sprite.play(nombre)
	elif sprite.sprite_frames.has_animation("idle"):
		if sprite.animation != "idle" or not sprite.is_playing():
			sprite.play("idle")
