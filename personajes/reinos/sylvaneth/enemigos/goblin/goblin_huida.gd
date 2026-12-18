class_name GoblinHuida
extends RefCounted
## Huida guionizada (p. ej. la criatura de los ruidos de e2): corre en una dirección, ignora al jugador y no daña.

var g: Goblin
var _dir: float = 1.0
var _vel: float = 240.0


func _init(dueno: Goblin) -> void:
	g = dueno


func iniciar(dir: float, vel: float) -> void:
	if g.estado_actual == Goblin.Estado.MUERTO:
		return
	if g.estado_actual == Goblin.Estado.ATAQUE:
		g.ataque.terminar()
	g.huyendo = true
	_dir = signf(dir) if dir != 0.0 else 1.0
	_vel = vel
	g.direccion_movimiento = _dir
	g.objetivo_jugador = null
	g.estado_actual = Goblin.Estado.PATRULLA
	g.movimiento.actualizar_raycasts()
	if g.hitbox:
		g.hitbox.set_deferred("monitoring", false)


## Salta lo que le cierre el paso.
func procesar(delta: float) -> void:
	g.velocity.x = move_toward(g.velocity.x, _dir * _vel, g.aceleracion * 2.0 * delta)
	if g.is_on_floor() and g.is_on_wall():
		g.velocity.y = -380.0
