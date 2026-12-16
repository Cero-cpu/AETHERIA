extends Node
## Capturas del minimapa y de la pantalla de mapa (con ventana, no headless).
## godot --path . res://capitulos/cap1/pruebas/captura_mapa.tscn --resolution 1152x648 -- <ancho_base> <alto_base> <etiqueta> [notch|todo]
## Guarda <dir>/minimapa_e2_<etiqueta>.png y mapa_e2_<etiqueta>.png (dir = user://capturas o la ruta en CAPTURAS_DIR).

const E2 := "res://capitulos/cap1/escenas/c1_e2_sendero.tscn"
const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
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
	var w := get_window()
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = Vector2i(int(a[0]), int(a[1]))
	var etq: String = a[2]
	if a.size() > 3 and a[3] == "notch":
		ZonaSegura.simulada = Vector4(40, 0, 40, 0)
		get_viewport().size_changed.emit()   # reaplica la zona segura a los Control ya vinculados
	var dir := OS.get_environment("CAPTURAS_DIR")
	if dir == "":
		dir = ProjectSettings.globalize_path("user://capturas")
	DirAccess.make_dir_recursive_absolute(dir)
	Partida.ruta_guardado = "user://pruebas/partida.json"
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	Mundo.visitadas["c1_e1_cabana"] = true
	SceneManager.change_scene(E2, "inicio")
	await SceneManager.escena_lista
	Mundo.visitadas["c1_e3_bosque_marchito"] = true
	Mundo.checkpoints_activados["cp_e2_entrada"] = "c1_e2_sendero"
	if a.size() > 3 and a[3] == "todo":   # todas las salas descubiertas y guardados activos
		for sid in DatosMapa.salas():
			Mundo.visitadas[sid] = true
		for cp in DatosMapa.cargar().get("checkpoints", []):
			Mundo.checkpoints_activados[cp.id] = cp.sala
	Mundo.descubrimiento_cambiado.emit()
	await get_tree().create_timer(1.0).timeout
	DialogueManager.is_active = false
	var j: PersonajeBase = get_tree().get_first_node_in_group("player")
	j.entrada_bloqueada = false
	j.global_position = Vector2(1200, -40)
	await get_tree().create_timer(1.2).timeout
	_guardar(dir + "/minimapa_e2_" + etq + ".png")
	var hud_pm: Node = Hud.find_children("*", "PantallaMapa", true, false)[0]
	print("puede_abrir=", hud_pm.puede_abrir(), " dlg=", DialogueManager.is_active, " bloq=", j.entrada_bloqueada)
	await get_tree().process_frame
	Input.action_press("mapa")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("mapa")
	await get_tree().create_timer(0.5).timeout
	_guardar(dir + "/mapa_e2_" + etq + ".png")
	hud_pm.call("_zoom_por", 0.01)   # zoom mínimo: todo lo descubierto
	await get_tree().create_timer(0.6).timeout
	_guardar(dir + "/mapa_e2_" + etq + "_lejos.png")
	get_tree().quit()

func _guardar(ruta: String) -> void:
	var img := get_viewport().get_texture().get_image()
	print("captura ", ruta, " ", img.get_size(), " ", img.save_png(ruta))
