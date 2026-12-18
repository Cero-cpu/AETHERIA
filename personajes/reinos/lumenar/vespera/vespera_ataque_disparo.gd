class_name VesperaAtaqueDisparo
extends RefCounted
## Crea y lanza la bola de energía del ataque básico de Vespera.

var personaje: Node
var escena: PackedScene
var offset: Vector2
var sacudida: float


func _init(dueno: Node, escena_proyectil: PackedScene, offset_disparo: Vector2, sacudida_disparo: float) -> void:
	personaje = dueno
	escena = escena_proyectil
	offset = offset_disparo
	sacudida = sacudida_disparo


## Devuelve true si el proyectil salió.
func disparar() -> bool:
	if not is_instance_valid(personaje) or personaje.is_dead or personaje.is_hit:
		return false
	if not escena:
		return false
	var proyectil := escena.instantiate() as Area2D
	if not proyectil:
		return false

	var dir_x: float = personaje.facing_direction
	if "direccion" in proyectil:
		proyectil.set("direccion", Vector2(dir_x, 0.0))
	var spawn_pos: Vector2 = personaje.global_position + Vector2(offset.x * dir_x, offset.y)
	proyectil.global_position = spawn_pos

	var sprite := proyectil.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite:
		sprite.flip_h = (dir_x < 0.0)

	var padre: Node = personaje.get_parent()
	if padre:
		padre.add_child(proyectil)
		BolaFuegoArte.lanzar_destello(padre, spawn_pos - Vector2(6.0 * dir_x, 0.0), dir_x)
	if sacudida > 0.0:
		Juice.shake(sacudida)
	return true
