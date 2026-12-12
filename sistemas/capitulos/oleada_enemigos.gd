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
