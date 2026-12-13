extends Node
## Captura de un diálogo en pantalla (con ventana).
## godot --path . res://capitulos/cap1/pruebas/captura_dialogo.tscn --resolution 1152x648 -- <dialogo.json> <salida_prefijo> [n_capturas]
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
	var n := int(a[2]) if a.size() > 2 else 3
	DialogueManager.start_dialogue(a[0])
	await get_tree().create_timer(1.5).timeout
	for i in n:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [a[1], i])
		print("captura ", i)
		for k in 2:   # 1ª pulsación completa el texto; 2ª pasa a la línea siguiente
			_pulsar()
			await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(0.8).timeout
	get_tree().quit()

func _pulsar() -> void:
	for presionado in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER
		ev.physical_keycode = KEY_ENTER
		ev.pressed = presionado
		Input.parse_input_event(ev)
