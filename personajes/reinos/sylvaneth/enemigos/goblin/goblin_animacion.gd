class_name GoblinAnimacion
extends RefCounted
## Orientación del sprite y elección de idle/run del Goblin.

var g: Goblin


func _init(dueno: Goblin) -> void:
	g = dueno


func actualizar() -> void:
	var sprite := g.animated_sprite
	if g.direccion_movimiento != 0.0 and sprite:
		sprite.flip_h = g.direccion_movimiento < 0.0
	if not sprite or g.estado_actual == Goblin.Estado.STUNNED:
		return
	if g.estado_actual == Goblin.Estado.ATAQUE:
		return   # la animación de ataque se termina sola (on_animacion_terminada)
	var frames := sprite.sprite_frames
	if absf(g.velocity.x) > 20.0 and frames.has_animation("run"):
		# patrulla (65) trota, persecución (120) y huida (240) corren
		sprite.speed_scale = clampf(absf(g.velocity.x) / g.velocidad_persecucion, 0.6, 1.4)
		sprite.play("run")
	elif frames.has_animation("idle"):
		sprite.speed_scale = 1.0
		sprite.play("idle")
