class_name PlazaMuro
extends RefCounted
## Muro invisible de colisión (capa 1) de la plaza: bordes del suelo y límites de la arena.


static func crear(x: float) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 900)
	cs.shape = r
	b.add_child(cs)
	b.position = Vector2(x, -300)
	return b
