extends Node
## Captura de cualquier sala para revisión visual.
## godot --path . res://capitulos/cap1/pruebas/captura_vista.tscn --resolution 1152x648 -- <escena.tscn> <x> <y> <salida.png> [zoom] [sello|pausa]
var _ejecutor := false

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	get_tree().root.add_child.call_deferred(e)

func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.ruta_guardado = "user://pruebas/partida.json"
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	SceneManager.change_scene(a[0], "inicio")
	await SceneManager.escena_lista
	await get_tree().create_timer(1.0).timeout
	if DialogueManager.is_active:   # diálogos de entrada (p. ej. la cabaña): se saltan para ver la sala
		DialogueManager.skip_dialogue()
		await get_tree().create_timer(1.5).timeout
	DialogueManager.is_active = false
	var j: PersonajeBase = get_tree().get_first_node_in_group("player")
	j.entrada_bloqueada = false
	j.global_position = Vector2(float(a[1]), float(a[2]))
	if a.size() > 4:
		var cam := get_viewport().get_camera_2d()
		if cam:
			cam.zoom = Vector2.ONE * float(a[4])
	if a.size() > 5 and a[5] == "sello":
		SelloAstral.invocar_en(j.global_position + Vector2(50, 0), true, 4.0)
	if a.size() > 5 and a[5] == "pausa":
		Pausa.abrir()
	await get_tree().create_timer(3.0).timeout   # deja que la cámara alcance al jugador
	var img := get_viewport().get_texture().get_image()
	print("captura ", a[3], " ", img.save_png(a[3]))
	get_tree().quit()
