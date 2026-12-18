class_name VesperaFuegoEfectos
extends RefCounted
## Efectos sueltos de la bola de fuego (se borran solos): impacto, destello y chispas.


## Estallido en `pos`. escala 1 = impacto normal; 0.5 = chispazo pequeño al agotarse el proyectil.
static func lanzar_impacto(padre: Node, pos: Vector2, escala: float = 1.0) -> void:
	if padre == null:
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = BolaFuegoArte.impacto()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * BolaFuegoArte.ESCALA * escala
	s.z_index = 3
	s.global_position = pos
	padre.add_child(s)
	s.play("default")
	s.animation_finished.connect(s.queue_free)
	_chispas_sueltas(padre, pos, 10, 70.0 * escala)


## Fogonazo en la mano al lanzar. `dir`: +1 derecha, -1 izquierda.
static func lanzar_destello(padre: Node, pos: Vector2, dir: float) -> void:
	if padre == null:
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = BolaFuegoArte.destello()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(BolaFuegoArte.ESCALA * dir, BolaFuegoArte.ESCALA)
	s.z_index = 3
	s.global_position = pos
	padre.add_child(s)
	s.play("default")
	s.animation_finished.connect(s.queue_free)


static func _chispas_sueltas(padre: Node, pos: Vector2, cantidad: int, vel: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = cantidad
	p.lifetime = 0.4
	p.local_coords = false
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	var rampa := Gradient.new()
	rampa.set_color(0, VesperaFuegoPaleta.C_CLARO)
	rampa.set_color(1, Color(VesperaFuegoPaleta.C_VIOLETA, 0.0))
	p.color_ramp = rampa
	p.z_index = 3
	p.global_position = pos
	padre.add_child(p)
	p.emitting = true
	padre.get_tree().create_timer(0.6, false).timeout.connect(p.queue_free)
