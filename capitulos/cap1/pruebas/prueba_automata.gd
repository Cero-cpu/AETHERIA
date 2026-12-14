extends Node
## Prueba: el Vigía de Lumenar rota sus diálogos en orden al interactuar.
## godot --headless --path . res://capitulos/cap1/pruebas/prueba_automata.tscn
var _ejecutor := false
var _ok := true

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	get_tree().root.add_child.call_deferred(e)

func _chk(c: bool, m: String) -> void:
	print(("OK: " if c else "FAIL: ") + m)
	if not c:
		_ok = false

func _correr() -> void:
	Partida.ruta_guardado = "user://pruebas/partida.json"
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	SceneManager.change_scene("res://capitulos/cap1/escenas/c1_e4_lumenar.tscn", "inicio")
	await SceneManager.escena_lista
	await get_tree().create_timer(1.0).timeout
	DialogueManager.is_active = false
	var npc: AutomataNpc = get_tree().get_first_node_in_group("automatas")
	_chk(npc != null, "hay un AutomataNpc en la sala 4")
	var inter: Interactuable = npc.get_node("Interactuable")
	var vistos: Array[String] = []
	DialogueManager.dialogue_started.connect(func(ruta: String): vistos.append(ruta.get_file()))
	for i in 5:
		inter.interactuar()
		await get_tree().process_frame
		_chk(vistos.size() == i + 1 and DialogueManager.is_active, "interacción %d inicia diálogo (%s)" % [i + 1, vistos[i] if vistos.size() > i else "-"])
		DialogueManager.skip_dialogue()
		await get_tree().create_timer(0.6).timeout
		DialogueManager.is_active = false
	_chk(vistos[0] == "c1_e4_automata_1.json" and vistos[1] == "c1_e4_automata_2.json" and vistos[3] == "c1_e4_automata_4.json", "rota en orden")
	_chk(vistos[4] == vistos[0], "tras el último vuelve al primero")
	print("RESULTADO: ", "OK" if _ok else "FALLOS")
	get_tree().quit(0 if _ok else 1)
