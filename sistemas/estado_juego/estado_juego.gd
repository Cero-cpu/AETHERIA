extends Node
## Autoload EstadoJuego: ingredientes, flags de progreso y habilidades permitidas.

const Atajos := preload("res://sistemas/estado_juego/atajos_teclado.gd")

signal ingredientes_cambiados(id: String, total: int)
signal habilidades_cambiadas(permitidas: Array[String])
## Un hecho de sala se ha escrito (clave completa en flags: "<sala>/<clave>").
signal hecho_marcado(sala: String, clave: String)

var ingredientes: Dictionary = {}
var flags: Dictionary = {}
## Acciones permitidas. [] = todas.
var habilidades: Array[String] = []
## Habilidades ganadas de forma permanente (se guardan). `habilidades` es la lista efectiva.
var habilidades_desbloqueadas: Array[String] = []

var _instantanea: Dictionary = {}
## true mientras se recarga la escena tras morir (los directores no reinician el progreso)
var reintentando := false

func _ready() -> void:
	Atajos.registrar()

func agregar_ingrediente(id: String, n: int = 1) -> void:
	ingredientes[id] = int(ingredientes.get(id, 0)) + n
	ingredientes_cambiados.emit(id, ingredientes[id])

func set_habilidades(lista: Array[String]) -> void:
	habilidades = lista.duplicate()
	for p in get_tree().get_nodes_in_group("player"):
		if "acciones_permitidas" in p:
			p.acciones_permitidas = habilidades.duplicate()
	habilidades_cambiadas.emit(habilidades)

## Reinicia el progreso del capítulo (conserva cap1_completado).
func reiniciar() -> void:
	var completado = flags.get("cap1_completado", false)
	flags.clear()
	if completado:
		flags["cap1_completado"] = true
	ingredientes.clear()
	habilidades.clear()
	habilidades_desbloqueadas.clear()
	_instantanea.clear()
	reintentando = false

func guardar_instantanea() -> void:
	_instantanea = {
		"ingredientes": ingredientes.duplicate(true),
		"flags": flags.duplicate(true),
		"habilidades": habilidades.duplicate(),
		"habilidades_desbloqueadas": habilidades_desbloqueadas.duplicate(),
	}

func restaurar_instantanea() -> void:
	if _instantanea.is_empty():
		return
	ingredientes = _instantanea["ingredientes"].duplicate(true)
	flags = _instantanea["flags"].duplicate(true)
	habilidades.assign(_instantanea["habilidades"])
	habilidades_desbloqueadas.assign(_instantanea.get("habilidades_desbloqueadas", []))
	for id in ingredientes:
		ingredientes_cambiados.emit(id, ingredientes[id])

func reintentar_escena() -> void:
	if DialogueManager.is_active:
		DialogueManager.skip_dialogue()
	reintentando = true
	restaurar_instantanea()
	var escena := get_tree().current_scene
	if escena == null or escena.scene_file_path.is_empty():
		return
	var spawn: String = SceneManager.current_spawn_door_id
	SceneManager.change_scene(escena.scene_file_path, spawn if spawn != "" else "inicio", false, "fundido")

## Hechos de sala: claves "<sala_id>/<clave>" en `flags`.
func hecho(sala: String, clave: String) -> bool:
	return bool(flags.get(sala + "/" + clave, false))

func marcar_hecho(sala: String, clave: String, valor := true) -> void:
	flags[sala + "/" + clave] = valor
	hecho_marcado.emit(sala, clave)

## Añade habilidades permanentes. Ignora ids reservados que empiezan por "__".
func desbloquear_habilidades(lista: Array[String]) -> void:
	for h in lista:
		if h.begins_with("__"):
			continue
		if not habilidades_desbloqueadas.has(h):
			habilidades_desbloqueadas.append(h)

func a_diccionario() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"ingredientes": ingredientes.duplicate(true),
		"habilidades_desbloqueadas": habilidades_desbloqueadas.duplicate(),
	}

func desde_diccionario(d: Dictionary) -> void:
	flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	ingredientes.clear()
	var ing: Dictionary = d.get("ingredientes", {})
	for id in ing:
		ingredientes[str(id)] = int(ing[id])
	habilidades_desbloqueadas.clear()
	for h in d.get("habilidades_desbloqueadas", []):
		habilidades_desbloqueadas.append(str(h))
	for id in ingredientes:
		ingredientes_cambiados.emit(id, ingredientes[id])
