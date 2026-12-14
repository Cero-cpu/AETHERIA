extends Node
## Captura del iris a mitad de cierre/apertura y de los títulos de cine.
## godot --path . res://capitulos/cap1/pruebas/captura_transicion.tscn --resolution 1152x648 -- <carpeta_salida>
var _ejecutor := false

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	get_tree().root.add_child.call_deferred(e)

func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	print("captura ", ruta, " ", get_viewport().get_texture().get_image().save_png(ruta))

func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := a[0]
	Partida.ruta_guardado = "user://pruebas/partida.json"
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	SceneManager.change_scene("res://capitulos/cap1/escenas/c1_e2_sendero.tscn", "inicio", false, "fundido")
	await SceneManager.escena_lista
	await get_tree().create_timer(2.5).timeout
	# Iris: cierre a medias (la ruta larga dura ~0.8 s) y apertura a medias.
	SceneManager.change_scene("res://capitulos/cap1/escenas/c1_e3_bosque_marchito.tscn", "inicio")
	await get_tree().create_timer(0.42).timeout
	await _foto(dir + "/iris_cierre.png")
	await SceneManager.escena_lista
	await get_tree().create_timer(0.4).timeout
	await _foto(dir + "/iris_apertura.png")
	await get_tree().create_timer(2.0).timeout
	# Títulos (sin diálogos de entrada, para verlos limpios)
	if DialogueManager.is_active:
		DialogueManager.skip_dialogue()
		await get_tree().create_timer(1.5).timeout
	DialogueManager.is_active = false
	var t := TituloCine.capitulo(1, "El despertar del Velo")
	await get_tree().create_timer(1.6).timeout
	await _foto(dir + "/titulo_capitulo_a.png")
	await get_tree().create_timer(2.2).timeout
	await _foto(dir + "/titulo_capitulo_b.png")
	await t.terminado
	TituloCine.zona("Lumenar")
	await get_tree().create_timer(1.8).timeout
	await _foto(dir + "/titulo_zona.png")
	get_tree().quit()
