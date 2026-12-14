class_name OleadaEnemigos
extends Node2D
## Genera enemigos en cada hijo Marker2D y avisa al derrotarlos a todos.
## Contrato de enemigo: grupo "enemigos", recibir_dano(c, origen), aplicar_stun(d), signal enemigo_muerto.

signal oleada_completada

@export var escenas: Array[PackedScene] = []
## Si hay menos escenas que spawns se reutilizan en ciclo.
var enemigos: Array[Node] = []
var _pendientes := 0
var _contados := {}
var _iniciada := false

func iniciar() -> void:
	if _iniciada:
		return
	_iniciada = true
	var spawns: Array[Marker2D] = []
	for h in get_children():
		if h is Marker2D:
			spawns.append(h)
	if escenas.is_empty() or spawns.is_empty():
		oleada_completada.emit.call_deferred()
		return
	for i in spawns.size():
		var e := escenas[i % escenas.size()].instantiate()
		add_child(e)
		if e is Node2D:
			e.global_position = spawns[i].global_position
			sacar_del_suelo(e)
		enemigos.append(e)
		_pendientes += 1
		if e.has_signal("enemigo_muerto"):
			e.connect("enemigo_muerto", _contar.bind(e))
		e.tree_exited.connect(_contar.bind(e))

func _contar(e: Node) -> void:
	var id := e.get_instance_id()
	if _contados.has(id):
		return
	_contados[id] = true
	_pendientes -= 1
	if _pendientes <= 0:
		oleada_completada.emit()

## Un spawn colocado dentro del tilemap deja al enemigo incrustado y congelado en el aire (no se despenetra).
## Lo sube en pasos de 4 px hasta que su colision (capa 1) quede libre. Sirve para cualquier CharacterBody2D.
static func sacar_del_suelo(e: Node2D, max_px := 160.0) -> void:
	if not (e is CharacterBody2D) or not e.is_inside_tree():
		return
	var cs := e.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null or cs.shape == null:
		return
	var espacio := e.get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = cs.shape
	q.collision_mask = 1
	q.margin = 0.0
	var subido := 0.0
	while subido <= max_px:
		q.transform = Transform2D(cs.global_rotation, cs.global_position + Vector2(0.0, -subido))
		if espacio.intersect_shape(q, 1).is_empty():
			break
		subido += 4.0
	if subido > 0.0 and subido <= max_px:
		e.global_position.y -= subido
