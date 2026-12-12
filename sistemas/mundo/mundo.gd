extends Node
## Autoload Mundo: geografía en ejecución (registro de salas, sala actual, visitadas,
## puertas/spawns/checkpoints creados desde datos). No escribe en disco.

signal sala_entrada(sala_id: String)
signal descubrimiento_cambiado

const CAPITULOS := ["res://capitulos/cap1/mundo_cap1.gd"]
const SPAWN_SCRIPT := preload("res://sistemas/scene_transition/spawn_point.gd")
const PUNTO_ESCENA := "res://sistemas/partida/punto_guardado.tscn"

## "" fuera de salas (menú, c1_fin); validar con _raiz == current_scene.
var sala_actual := ""
var spawn_entrada := "inicio"
var visitadas: Dictionary = {}
var checkpoints_activados: Dictionary = {}

var _salas: Dictionary = {}
var _raiz: Node = null
var _puertas: Array = []
var _puntos: Dictionary = {}

func _ready() -> void:
	for ruta in CAPITULOS:
		var sc: Script = load(ruta)
		var m: Dictionary = sc.get_script_constant_map()
		_salas.merge(m.get("SALAS", {}))

func id_de_escena(raiz: Node) -> String:
	return id_de_ruta(raiz.scene_file_path) if raiz else ""

func id_de_ruta(ruta: String) -> String:
	return ruta.get_file().get_basename()

func existe(sala_id: String) -> bool:
	return _salas.has(sala_id)

func ruta_de(sala_id: String) -> String:
	return _salas.get(sala_id, {}).get("ruta", "")

func datos_sala(sala_id: String) -> Dictionary:
	return _salas.get(sala_id, {})

func nombre_sala(sala_id: String) -> String:
	return _salas.get(sala_id, {}).get("nombre", sala_id)

## El padre está «ocupado» durante el _ready del director: los nodos se añaden diferidos.
func preparar_sala(raiz: Node, _director: Node) -> void:
	_raiz = raiz
	sala_actual = id_de_escena(raiz)
	spawn_entrada = SceneManager.current_spawn_door_id if SceneManager.current_spawn_door_id != "" else "inicio"
	_puertas.clear()
	_puntos.clear()
	var d := datos_sala(sala_actual)
	if d.is_empty():
		push_warning("Mundo: sala sin datos " + sala_actual)
		return
	var cont := Node2D.new()
	cont.name = "MundoRuntime"
	for sid in d.get("spawns", {}):
		if _hay_nodo_con_id(raiz, sid):
			continue
		var m := Marker2D.new()
		m.set_script(SPAWN_SCRIPT)
		m.set("door_id", sid)
		m.name = "Spawn_" + sid
		m.position = d.spawns[sid]
		cont.add_child(m)
	for pid in d.get("puertas", {}):
		var p: Dictionary = d.puertas[pid]
		if p.has("existente") or _hay_nodo_con_id(raiz, pid, true):
			continue
		var pu := PuertaSala.crear(pid, p)
		cont.add_child(pu)
		_puertas.append(pu)
	if ResourceLoader.exists(PUNTO_ESCENA):     # lo aporta la tarea A; sin ella no hay checkpoints
		for cid in d.get("checkpoints", {}):
			if _hay_nodo_con_id(raiz, cid):
				continue
			var c: Dictionary = d.checkpoints[cid]
			var cp := (load(PUNTO_ESCENA) as PackedScene).instantiate()
			cp.id = cid
			cp.automatico = c.get("modo", "auto") == "auto"
			cp.habilitado = c.get("habilitado", true)
			cp.position = c.pos
			cont.add_child(cp)
			_puntos[cid] = cp
	raiz.add_child.call_deferred(cont)
	if not visitadas.has(sala_actual):
		visitadas[sala_actual] = true
		descubrimiento_cambiado.emit()
	sala_entrada.emit(sala_actual)

## ¿Hay ya un nodo colocado a mano con ese id? (spawn/checkpoint: get_door_id; puerta: PuertaSala.id)
func _hay_nodo_con_id(raiz: Node, id: String, puerta := false) -> bool:
	for n in raiz.find_children("*", "", true, false):
		if puerta:
			if n is PuertaSala and n.id == id:
				return true
		elif n.has_method("get_door_id") and n.get_door_id() == id:
			return true
	return false

func puertas() -> Array:
	return _puertas.filter(func(p): return is_instance_valid(p))

func punto(cp_id: String) -> Node:
	var p = _puntos.get(cp_id, null)
	if is_instance_valid(p):
		return p
	for n in get_tree().get_nodes_in_group("puntos_guardado"):
		if n.has_method("get_door_id") and n.get_door_id() == cp_id:
			return n
	return null

func habilitar_punto(cp_id: String, si: bool) -> void:
	var p := punto(cp_id)
	if p != null:
		p.set("habilitado", si)

func reiniciar() -> void:
	visitadas.clear()
	checkpoints_activados.clear()
	descubrimiento_cambiado.emit()

func a_diccionario() -> Dictionary:
	return {"visitadas": visitadas.keys(), "checkpoints_activados": checkpoints_activados.duplicate()}

func desde_diccionario(d: Dictionary) -> void:
	visitadas.clear()
	for s in d.get("visitadas", []):
		visitadas[str(s)] = true
	checkpoints_activados.clear()
	var ca: Dictionary = d.get("checkpoints_activados", {})
	for k in ca:
		checkpoints_activados[str(k)] = str(ca[k])
	descubrimiento_cambiado.emit()
