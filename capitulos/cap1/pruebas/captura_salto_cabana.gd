extends Node
## Salta en la cabaña y captura en lo alto del salto (¿se ve algo sobre el techo?).
## godot --path . res://capitulos/cap1/pruebas/captura_salto_cabana.tscn --resolution WxH -- <salida_prefijo>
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
	SceneManager.change_scene("res://capitulos/cap1/escenas/c1_e1_cabana.tscn", "inicio")
	await SceneManager.escena_lista
	await get_tree().create_timer(1.0).timeout
	if DialogueManager.is_active:
		DialogueManager.skip_dialogue()
		await get_tree().create_timer(1.5).timeout
	DialogueManager.is_active = false
	var j: PersonajeBase = get_tree().get_first_node_in_group("player")
	j.entrada_bloqueada = false
	var d = get_tree().current_scene
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 25000:
		if d.get("_negro") != null and d._negro.color.a < 0.02 and not j.entrada_bloqueada:
			break
		DialogueManager.is_active = false
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var cam := get_viewport().get_camera_2d()
	print("zoom ", cam.zoom, " limites t=", cam.limit_top, " b=", cam.limit_bottom)
	if a.size() > 1 and a[1] == "suelo":
		cam.zoom = Vector2.ONE * float(a[2]) if a.size() > 2 else cam.zoom
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("%s_suelo.png" % a[0])
		get_tree().quit()
		return
	# salto: mantiene la tecla y captura varias veces en el ascenso
	if a.size() > 1 and a[1] == "alto":
		j.global_position.y = -190.0
		j.velocity = Vector2.ZERO
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png("%s_alto.png" % a[0])
		print("alto: cam ", cam.get_screen_center_position(), " zoom ", cam.zoom)
		get_tree().quit()
		return
	Input.action_press("salto")
	var miny := 1e9
	for i in 40:
		await get_tree().physics_frame
		miny = minf(miny, j.global_position.y)
		if i in [12, 20, 28]:
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i])
	Input.action_release("salto")
	print("y minima ", miny, " cam centro ", cam.get_screen_center_position())
	get_tree().quit()
