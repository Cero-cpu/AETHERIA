extends Node
## Vídeo vertical 1080x1920 (TikTok). Render propio en un SubViewport y guarda PNG por fotograma en CARPETA.
## Uso: CARPETA=/ruta godot --path . --write-movie /tmp/x.avi --fixed-fps 60 res://capitulos/cap1/pruebas/grabar_video_vertical.tscn
var _sala: Node
var _vp: SubViewport
var _txt: Label
var _n := 0
var _carpeta := OS.get_environment("CARPETA")
var _grabando := true

func _p(a: String, v: bool) -> void:
	if v: Input.action_press(a)
	else: Input.action_release(a)

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _saltar(mantener: float) -> void:
	_p("ui_accept", true)
	await _esperar(mantener)
	_p("ui_accept", false)

func _dash() -> void:
	_p("dash", true); await _esperar(0.05); _p("dash", false)

func _texto(t: String, dur: float) -> void:
	_txt.text = t
	_txt.visible = true
	await _esperar(dur)
	_txt.visible = false

func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_sala = load("res://capitulos/cap1/pruebas/sala_pruebas.tscn").instantiate()
	_vp.add_child(_sala)
	var capa := CanvasLayer.new()
	_vp.add_child(capa)
	_txt = Label.new()
	_txt.size = Vector2(1080, 400)
	_txt.position = Vector2(0, 150)
	_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt.add_theme_font_size_override("font_size", 96)
	_txt.add_theme_color_override("font_color", Color.WHITE)
	_txt.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.3))
	_txt.add_theme_constant_override("outline_size", 24)
	capa.add_child(_txt)
	_encuadre.call_deferred()
	_guion.call_deferred()
	_capturar.call_deferred()

func _encuadre() -> void:
	var cam: Camera2D = _sala.get_node("Personaje/Vespera/Camera2D")
	cam.zoom = Vector2(6.0, 6.0)
	cam.limit_bottom = 80
	cam.position_smoothing_enabled = true
	_sala.get_node("Interfaz").visible = false

func _capturar() -> void:
	while _grabando:
		await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png("%s/f%05d.png" % [_carpeta, _n])
		_n += 1

func _guion() -> void:
	_p("ui_right", true)                       # ya en movimiento desde el primer fotograma
	_texto("Hice un juego yo solo", 1.6)
	await _esperar(0.2)
	await _saltar(0.5)
	await _esperar(0.45)
	_texto("DOBLE SALTO", 0.9)
	await _saltar(0.15)
	await _esperar(0.22)
	await _saltar(0.4)
	await _esperar(0.6)
	_texto("DASH", 0.8)
	await _dash()
	await _esperar(0.7)
	_p("ui_right", false); _p("ui_left", true)
	await _esperar(0.35)
	_texto("saltos cortos o largos", 1.4)
	for i in 3:
		await _saltar(0.07)
		await _esperar(0.4)
	await _saltar(0.5)
	await _esperar(0.22)
	await _dash()
	await _esperar(0.7)
	_p("ui_left", false)
	_texto("¿Qué le añado primero?", 1.8)
	await _esperar(1.8)
	_grabando = false
	await get_tree().process_frame
	get_tree().quit(0)
