extends Node
## Autoload EstadoJuego: ingredientes, flags de progreso y habilidades permitidas.

const Atajos := preload("res://sistemas/estado_juego/atajos_teclado.gd")

signal ingredientes_cambiados(id: String, total: int)
signal habilidades_cambiadas(permitidas: Array[String])

var ingredientes: Dictionary = {}
var flags: Dictionary = {}
## Acciones permitidas. [] = todas.
var habilidades: Array[String] = []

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
	_instantanea.clear()
	reintentando = false

func guardar_instantanea() -> void:
	_instantanea = {
		"ingredientes": ingredientes.duplicate(true),
		"flags": flags.duplicate(true),
		"habilidades": habilidades.duplicate(),
	}

func restaurar_instantanea() -> void:
	if _instantanea.is_empty():
		return
	ingredientes = _instantanea["ingredientes"].duplicate(true)
	flags = _instantanea["flags"].duplicate(true)
	habilidades.assign(_instantanea["habilidades"])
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
	SceneManager.change_scene(escena.scene_file_path, "inicio")
