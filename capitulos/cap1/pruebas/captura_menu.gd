extends Node
## Captura del menú (modo "menu", "menu_partida") o de un punto de guardado ("punto") con ventana.
## godot --path . res://capitulos/cap1/pruebas/captura_menu.tscn --resolution 1600x720 -- modo salida.png
## Guarda en user://pruebas (nunca la partida real).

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
	var args := OS.get_cmdline_user_args()
	var modo: String = args[0] if args.size() > 0 else "menu"
	var salida: String = args[1] if args.size() > 1 else "user://capturas/menu.png"
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	Partida.ruta_guardado = "user://pruebas/partida.json"
	DirAccess.make_dir_recursive_absolute("user://pruebas")
	for ext in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Partida.ruta_guardado + ext))
	if modo == "menu_partida" or modo == "punto":
		Partida.activa = true
		Partida.tiempo_jugado = 1834.0
		Partida.posicion = {"sala": "c1_e3_bosque_marchito", "spawn": "inicio"}
		Partida.checkpoint = Partida.posicion.duplicate()
		Partida.guardar("captura")
		Partida.activa = false
	if modo == "punto":
		Partida.activa = true
		EstadoJuego.marcar_hecho("c1_e2_sendero", "completa")
		SceneManager.change_scene("res://capitulos/cap1/escenas/c1_e2_sendero.tscn", "inicio")
		await SceneManager.escena_lista
		await get_tree().create_timer(1.2).timeout
		var cp := Mundo.punto("cp_e2_entrada")
		var j := get_tree().get_first_node_in_group("player") as Node2D
		j.global_position = cp.global_position + Vector2(-70, 0)
		await get_tree().create_timer(0.3).timeout
		j.global_position = cp.global_position
		await get_tree().create_timer(0.5).timeout
		# cp_e2_entrada ya está activo (spawn en x=110): se captura el activo y se mueve al jugador cerca
	elif modo == "cabana":
		Partida.activa = true
		SceneManager.change_scene("res://capitulos/cap1/escenas/c1_e1_cabana.tscn", "inicio")
		await SceneManager.escena_lista
		await get_tree().create_timer(float(args[2]) if args.size() > 2 else 4.0).timeout
	else:
		var menu = load("res://ui/inicio_juego/menu_principal/menu_principal.tscn").instantiate()
		get_tree().root.add_child(menu)
		await get_tree().create_timer(3.4).timeout   # deja terminar la aparición desde negro
		if modo == "confirmar":
			menu._on_nueva()
			await get_tree().create_timer(0.3).timeout
		elif modo.begins_with("pagina:"):   # p. ej. pagina:audio → abre esa pantalla de opciones
			menu._abrir_pantalla(modo.get_slice(":", 1), null)
			await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(0.6).timeout
	if modo == "cabana":
		var ds = get_tree().root.find_child("DialogueScene", true, false)
		var db = ds.get_node("DialogueBox")
		print("DBG scene=", ds.get_global_rect(), " caja=", db.get_global_rect(), " vis=", get_viewport().get_visible_rect(), " win=", get_window().size, " marg=", load("res://sistemas/ui_tema/zona_segura.gd").margenes(get_viewport()))
	var img := get_viewport().get_texture().get_image()
	img.save_png(salida)
	print("captura guardada: ", salida, " ", img.get_size())
	for ext in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Partida.ruta_guardado + ext))
	get_tree().quit()
