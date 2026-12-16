class_name MenuOpciones
extends Control
## Pantallas secundarias del menú principal (estilo metroidvania clásico): Opciones (Audio, Video,
## Juego, Controles), Logros y Extras. Se construye por código; las opciones se aplican al instante
## y se guardan (audio en user://audio.cfg vía Audio, vibración vía Juice, video en user://video.cfg).

signal cerrado

const VIDEO_CFG := "user://video.cfg"
const C_TITULO := Color("#F4EEEE")
const C_TEXTO := Color("#CFC6C8")
const C_TENUE := Color("#B08A90")
const C_BORDE := Color("#120206")
const C_ROJO := Color("#E0203A")
static var _tex_tirador: Texture2D

var _fabrica: Callable          # crea las opciones de texto con rombos (menu_principal._boton_texto)
var _pila: Array[String] = []   # páginas abiertas, para volver atrás
var _titulo: Label
var _lista: VBoxContainer

## Aplica el video guardado (se llama al arrancar el menú).
static func aplicar_video_guardado() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(VIDEO_CFG) != OK:
		return
	if not OS.has_feature("mobile"):
		var completa := bool(cfg.get_value("video", "pantalla_completa", false))
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if completa else DisplayServer.WINDOW_MODE_WINDOWED)
	var vs := bool(cfg.get_value("video", "vsync", true))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs else DisplayServer.VSYNC_DISABLED)

func _init(fabrica: Callable) -> void:
	_fabrica = fabrica

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	centro.add_child(col)
	col.add_child(_centrado(OrnamentoMenu.new("corona")))
	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo(_titulo, 48, C_TITULO, 8)
	col.add_child(_titulo)
	col.add_child(_centrado(OrnamentoMenu.new("base")))
	var hueco := Control.new()
	hueco.custom_minimum_size.y = 10
	col.add_child(hueco)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 4)
	_lista.custom_minimum_size.x = 640
	col.add_child(_lista)

## Abre una página: "opciones", "audio", "video", "juego", "controles", "logros", "extras", "creditos".
func abrir(pagina: String) -> void:
	_pila.append(pagina)
	_construir(pagina)

func atras() -> void:
	Audio.sfx("ui_atras")
	_pila.pop_back()
	if _pila.is_empty():
		cerrado.emit()
	else:
		_construir(_pila.back())

func _construir(pagina: String) -> void:
	for n in _lista.get_children():
		_lista.remove_child(n)
		n.queue_free()
	match pagina:
		"opciones":
			_titulo.text = "Opciones"
			_opcion("Audio", abrir.bind("audio"))
			_opcion("Video", abrir.bind("video"))
			_opcion("Juego", abrir.bind("juego"))
			_opcion("Controles", abrir.bind("controles"))
		"audio":
			_titulo.text = "Audio"
			_deslizador("Volumen general", "Master")
			_deslizador("Música", "Music")
			_deslizador("Efectos", "SFX")
			_deslizador("Ambiente", "Ambience")
		"video":
			_titulo.text = "Video"
			if not OS.has_feature("mobile"):
				_interruptor("Pantalla completa",
					func() -> bool: return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN,
					func(v: bool) -> void:
						DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
						_guardar_video("pantalla_completa", v))
			_interruptor("Sincronización vertical",
				func() -> bool: return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED,
				func(v: bool) -> void:
					DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v else DisplayServer.VSYNC_DISABLED)
					_guardar_video("vsync", v))
		"juego":
			_titulo.text = "Juego"
			_interruptor("Vibración", func() -> bool: return Juice.vibracion_activa, func(v: bool) -> void: Juice.set_vibracion(v))
			_fila_fija("Idioma", "Español")
		"controles":
			_titulo.text = "Controles"
			_nota("Reasignar teclas y mando llegará pronto.")
			_fila_fija("Moverse", "A / D")
			_fila_fija("Saltar", "Espacio / W")
			_fila_fija("Atacar", "J")
			_fila_fija("Dash", "K / Shift")
			_fila_fija("Habilidad · Definitiva", "L · I")
			_fila_fija("Interactuar", "E")
			_fila_fija("Mapa", "M / Tab")
		"logros":
			_titulo.text = "Logros"
			_nota("Los logros llegarán en una próxima versión.")
		"extras":
			_titulo.text = "Extras"
			_opcion("Créditos", abrir.bind("creditos"))
			_opcion("Galería", Callable()).disabled = true
		"creditos":
			_titulo.text = "Créditos"
			_nota("Arte de fondo del menú (CC0, dominio público):")
			_fila_fija("Rocas, corales y ruina", "ansimuz")
			_fila_fija("Burbujas", "secondTuesday")
			_fila_fija("Algas altas", "Reactorcore")
	var volver := _opcion("Volver", atras)
	volver.add_theme_color_override("font_color", C_TENUE)
	await get_tree().process_frame
	for n in _lista.get_children():
		var c := _enfocable(n)
		if c and not (c is Button and (c as Button).disabled):
			c.grab_focus()
			break

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		atras()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- filas

func _opcion(texto: String, accion: Callable) -> Button:
	var b: Button = _fabrica.call(texto)
	if accion.is_valid():
		b.pressed.connect(accion)
	_lista.add_child(b)
	return b

## Deslizador de volumen: nombre a la izquierda, barra y valor 0–10 a la derecha.
func _deslizador(texto: String, bus: String) -> void:
	var fila := _fila(texto)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.1
	s.custom_minimum_size = Vector2(260, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value = Audio.get_volumen(bus)
	_estilo_carmesi(s)
	var val := Label.new()
	val.custom_minimum_size.x = 44
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_estilo(val, 24, C_TITULO, 5)
	val.text = str(roundi(s.value * 10))
	s.value_changed.connect(func(v: float) -> void:
		Audio.set_volumen(bus, v)
		val.text = str(roundi(v * 10))
		if bus != "Music":
			Audio.sfx("ui_hover", -6.0))
	_resaltar(fila.get_child(0) as Label, s)
	fila.add_child(s)
	fila.add_child(val)

## Deslizador en la paleta carmesí del menú (sin tocar el tema global, que usa también la pausa).
func _estilo_carmesi(s: HSlider) -> void:
	var pista := StyleBoxFlat.new()
	pista.bg_color = Color("#2A0509")
	pista.border_color = Color(C_ROJO, 0.5)
	pista.set_border_width_all(2)
	pista.content_margin_top = 4
	pista.content_margin_bottom = 4
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = C_ROJO
	lleno.content_margin_top = 4
	lleno.content_margin_bottom = 4
	s.add_theme_stylebox_override("slider", pista)
	s.add_theme_stylebox_override("grabber_area", lleno)
	s.add_theme_stylebox_override("grabber_area_highlight", lleno)
	if _tex_tirador == null:   # rombo blanco con borde rojo oscuro, en píxel
		var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
		for y in 18:
			for x in 18:
				var d := absi(x - 9) + absi(y - 9)
				if d <= 6:
					img.set_pixel(x, y, Color("#F4EEEE"))
				elif d <= 8:
					img.set_pixel(x, y, Color("#5E0812"))
		_tex_tirador = ImageTexture.create_from_image(img)
	for icono in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(icono, _tex_tirador)

## Interruptor Sí/No: la fila entera es un botón.
func _interruptor(texto: String, leer: Callable, escribir: Callable) -> void:
	var b: Button = _fabrica.call("")
	var pintar := func() -> void:
		b.text = "%s:  %s" % [texto, "Sí" if leer.call() else "No"]
	pintar.call()
	b.pressed.connect(func() -> void:
		escribir.call(not leer.call())
		pintar.call())
	_lista.add_child(b)

func _fila_fija(texto: String, valor: String) -> void:
	var fila := _fila(texto)
	var v := Label.new()
	v.text = valor
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilo(v, 22, C_TENUE, 5)
	fila.add_child(v)

func _nota(texto: String) -> void:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_estilo(l, 20, C_TENUE, 5)
	l.custom_minimum_size.y = 44
	_lista.add_child(l)

func _fila(texto: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	fila.custom_minimum_size.y = 40 if _pila.back() == "controles" else 50
	var l := Label.new()
	l.text = texto
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_estilo(l, 26, C_TEXTO, 6)
	fila.add_child(l)
	_lista.add_child(fila)
	return fila

## El nombre de la fila se ilumina cuando su control tiene el foco.
func _resaltar(l: Label, c: Control) -> void:
	c.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", C_TITULO))
	c.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", C_TEXTO))
	c.mouse_entered.connect(c.grab_focus)

func _enfocable(n: Node) -> Control:
	if n is Button or n is Slider:
		return n
	for h in n.get_children():
		var c := _enfocable(h)
		if c:
			return c
	return null

func _guardar_video(clave: String, valor: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(VIDEO_CFG)
	cfg.set_value("video", clave, valor)
	cfg.save(VIDEO_CFG)

func _estilo(l: Label, tam: int, color: Color, borde: int) -> void:
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", C_BORDE)
	l.add_theme_constant_override("outline_size", borde)

func _centrado(c: Control) -> Control:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc
