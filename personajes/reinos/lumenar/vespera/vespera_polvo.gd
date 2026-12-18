class_name VesperaPolvo
extends RefCounted
## Nube de polvo a los pies de Vespera al aterrizar.

var v: Vespera
var particulas: CPUParticles2D


func _init(dueno: Vespera) -> void:
	v = dueno


func crear(pos_base: Vector2, escala_base: Vector2) -> void:
	particulas = CPUParticles2D.new()
	particulas.emitting = false
	particulas.one_shot = true
	particulas.explosiveness = 0.9
	particulas.lifetime = 0.35
	particulas.amount = 10
	particulas.position = Vector2(pos_base.x, pos_base.y + Vespera.PIES_PX * escala_base.y)
	particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas.emission_rect_extents = Vector2(14, 1)
	particulas.direction = Vector2(0, -1)
	particulas.spread = 70.0
	particulas.gravity = Vector2(0, 120)
	particulas.initial_velocity_min = 25.0
	particulas.initial_velocity_max = 60.0
	particulas.scale_amount_min = 2.0
	particulas.scale_amount_max = 3.0
	particulas.color = Color(0.75, 0.82, 0.95, 0.55)
	v.add_child(particulas)


## k = intensidad del impacto (0..1).
func emitir(k: float) -> void:
	if particulas:
		particulas.amount = 6 + int(6.0 * k)
		particulas.restart()
