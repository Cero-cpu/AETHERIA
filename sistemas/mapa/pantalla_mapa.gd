class_name PantallaMapa
extends Control
## Pantalla de mapa a pantalla completa, estilo metroidvania: cada sala con su forma real (siluetas de
## generar_siluetas_mapa.gd), pasillos entre puertas, zonas con nombre, marcadores y cámara libre.
## Pausa el juego mientras está abierta (process_mode = ALWAYS).
## Controles: «mapa» (M, Tab) o Esc cierra · flechas/A-D/W-S o arrastrar: mover · rueda, pellizco, + / −,
## LB / RB: zoom · C o botón ◎: centrar en Vespera · tocar un cristal activo: viajar.

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
const COLOR_TEXTO := Color(0.933, 0.965, 0.996)
const COLOR_DORADO := Color(0.96, 0.8, 0.38)
const COLOR_SUAVE := Color(0.694, 0.78, 0.863)
const FONDO := Color(0.031, 0.051, 0.071)
const VISTA_INICIAL := 4200.0   ## px de mundo que caben a lo ancho al abrir
const ZOOM_MAX := 1.1
const VEL_PAN := 900.0          ## px de pantalla por segundo con teclado/mando
const M_UI := "res://assets/ui/mapa/"

var _lienzo: Control
var _lbl_zona: Label
var _lbl_sala: Label
var _lbl_progreso: Label
var _zona: Control
var _botones_ocultos := false
var _pulso := 0.0
var _xf := Transform2D.IDENTITY
var _sel := ""
var _btn_viajar: Button
var _lbl_sel: Label

# cámara (coordenadas de mapa)
var _centro := Vector2.ZERO
var _centro_obj := Vector2.ZERO
var _zoom := 0.4
var _zoom_obj := 0.4
var _zoom_min := 0.05
var _limites := Rect2()
# arrastre
var _toques := {}            # índice -> posición (pantalla táctil)
var _dist_pellizco := 0.0
var _arrastrando := false
var _movido := 0.0
var _pos_raton := Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_lienzo = Control.new()
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lienzo.clip_contents = true
	_lienzo.draw.connect(_dibujar_lienzo)
	add_child(_lienzo)
	_zona = Control.new()
	_zona.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zona)
	ZonaSegura.vincular(_zona)
	# Marco de plata con gemas (PixelLab) alrededor de toda la pantalla del mapa
	var marco := NinePatchRect.new()
	marco.texture = load(M_UI + "marco_mapa.png")
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		marco.set_patch_margin(lado, 16)
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.offset_left = 6
	marco.offset_top = 6
	marco.offset_right = -6
	marco.offset_bottom = -6
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zona.add_child(marco)

	# Cabecera: zona grande + sala (arriba a la izquierda)
	var cab := VBoxContainer.new()
	cab.position = Vector2(28, 18)
	cab.add_theme_constant_override("separation", 0)
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zona.add_child(cab)
	_lbl_zona = _label("", 30, COLOR_DORADO, 6)
	cab.add_child(_lbl_zona)
	_lbl_sala = _label("", 17, COLOR_TEXTO, 4)
	cab.add_child(_lbl_sala)

	var cerrar_b := _boton("Cerrar", Vector2(104, 52), 20)
	cerrar_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cerrar_b.offset_left = -118
	cerrar_b.offset_right = -14
	cerrar_b.offset_top = 14
	cerrar_b.offset_bottom = 66
	cerrar_b.pressed.connect(cerrar)
	_zona.add_child(cerrar_b)

	# Controles de cámara (útiles sobre todo en táctil): + − ◎ a la derecha
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.offset_left = -70
	col.offset_right = -14
	col.offset_top = -92
	col.offset_bottom = 92
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zona.add_child(col)
	for d in [["+", func(): _zoom_por(1.35)], ["−", func(): _zoom_por(1.0 / 1.35)], ["◎", _centrar_en_jugador]]:
		var b := _boton(d[0], Vector2(56, 56), 26)
		b.pressed.connect(d[1])
		col.add_child(b)

	# Pie: leyenda a la izquierda, progreso a la derecha
	_zona.add_child(_crear_leyenda())
	_lbl_progreso = _label("", 14, COLOR_SUAVE, 4)
	_lbl_progreso.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lbl_progreso.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_lbl_progreso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lbl_progreso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_progreso.offset_right = -24
	_lbl_progreso.offset_bottom = -14
	_zona.add_child(_lbl_progreso)

	_lbl_sel = _label("", 20, COLOR_DORADO, 5)
	_lbl_sel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_sel.offset_top = -150
	_lbl_sel.offset_bottom = -118
	_lbl_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zona.add_child(_lbl_sel)
	_btn_viajar = _boton("Viajar aquí", Vector2(200, 56), 22)
	_btn_viajar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_btn_viajar.offset_left = -100
	_btn_viajar.offset_right = 100
	_btn_viajar.offset_top = -114
	_btn_viajar.offset_bottom = -58
	_btn_viajar.visible = false
	_btn_viajar.pressed.connect(_viajar)
	_zona.add_child(_btn_viajar)

func _label(texto: String, tam: int, color: Color, contorno := 0) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if contorno > 0:
		l.add_theme_color_override("font_outline_color", DibujoMapa.C_CONTORNO)
		l.add_theme_constant_override("outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _boton(texto: String, tam: Vector2, fuente: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = tam
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fuente)
	for est in [["normal", "normal"], ["hover", "hover"], ["pressed", "pulsado"], ["focus", "hover"]]:
		var sb := StyleBoxTexture.new()
		sb.texture = load(M_UI + "boton_%s.png" % est[1])
		sb.set_texture_margin_all(16)
		sb.set_content_margin_all(10)
		b.add_theme_stylebox_override(est[0], sb)
	b.add_theme_color_override("font_color", Color("#E6F2FF"))
	b.add_theme_color_override("font_hover_color", Color("#9CF0E4"))
	b.add_theme_color_override("font_pressed_color", Color("#4DE0CC"))
	return b

func _crear_leyenda() -> Control:
	var flujo := HFlowContainer.new()
	flujo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	flujo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	flujo.offset_left = 24
	flujo.offset_right = 760
	flujo.offset_top = -40
	flujo.offset_bottom = -12
	flujo.add_theme_constant_override("h_separation", 16)
	flujo.add_theme_constant_override("v_separation", 2)
	flujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in [["jugador", "Tú"], ["guardado", "Guardado (toca para viajar)"], ["tienda", "Tienda"], ["jefe", "Jefe"], ["inexplorado", "Sin explorar"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := Control.new()
		chip.custom_minimum_size = Vector2(20, 20)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tipo: String = e[0]
		chip.draw.connect(func(): DibujoMapa.icono_leyenda(chip, tipo))
		h.add_child(chip)
		h.add_child(_label(e[1], 14, COLOR_SUAVE, 4))
		flujo.add_child(h)
	return flujo

func esta_abierta() -> bool:
	return visible

## El Hud (autoload) crea esta pantalla: se accede a él sin tipado para no crear una dependencia circular de scripts.
func _hud() -> Node:
	return get_node("/root/Hud")

func puede_abrir() -> bool:
	var hud := _hud()
	if not hud.visible or DialogueManager.is_active or SceneManager.cambiando or Pausa.esta_pausado():
		return false
	var j = hud.get("jugador")
	return is_instance_valid(j) and not j.is_dead and not j.entrada_bloqueada

func alternar() -> void:
	if visible:
		cerrar()
	else:
		abrir()

func abrir() -> void:
	if visible or not puede_abrir():
		return
	_botones_ocultos = _hud().pausar_botones_tactiles(true)
	_actualizar_textos()
	_seleccionar("")
	_toques.clear()
	_arrastrando = false
	visible = true
	get_tree().paused = true
	_preparar_camara()
	_lienzo.queue_redraw()

func cerrar(reanudar := true) -> void:
	if not visible:
		return
	visible = false
	if reanudar:
		get_tree().paused = false
	if _botones_ocultos:
		_hud().pausar_botones_tactiles(false)
	_botones_ocultos = false

# ─────────────────────────── cámara ───────────────────────────

## Límites = salas visitadas y sus vecinas; zoom mínimo = todo eso cabe en pantalla.
func _preparar_camara() -> void:
	var caja := Rect2()
	var hay := false
	var ids := {}
	for s in Mundo.visitadas:
		ids[s] = true
	for p in DatosMapa.cargar().get("puertas", []):
		if Mundo.visitadas.has(p.sala):
			ids[p.hacia] = true
	for s in ids:
		if DatosMapa.salas().has(s):
			var r := DatosMapa.rect_mapa(s)
			caja = r if not hay else caja.merge(r)
			hay = true
	if not hay:
		caja = Rect2(-500, -300, 1000, 600)
	_limites = caja
	var vista := _tam_vista()
	_zoom_min = minf((vista.x - 180.0) / (caja.size.x + 400.0), vista.y / (caja.size.y + 400.0))   # deja libre la columna de botones
	_zoom_obj = clampf(vista.x / VISTA_INICIAL, _zoom_min, ZOOM_MAX)
	_zoom = _zoom_obj
	_centro_obj = _pos_jugador()
	_limitar()
	_centro = _centro_obj

func _tam_vista() -> Vector2:
	return _lienzo.size if _lienzo.size.x > 0.0 else get_viewport_rect().size

func _pos_jugador() -> Vector2:
	var j := get_tree().get_first_node_in_group("player") as Node2D
	if j != null and DatosMapa.salas().has(Mundo.sala_actual):
		return DatosMapa.a_mapa(Mundo.sala_actual, j.global_position)
	return _limites.get_center()

func _centrar_en_jugador() -> void:
	_centro_obj = _pos_jugador()
	_limitar()

func _zoom_por(f: float, ancla_pantalla = null) -> void:
	var nuevo := clampf(_zoom_obj * f, _zoom_min, ZOOM_MAX)
	if ancla_pantalla is Vector2:
		# mantiene fijo bajo el dedo/ratón el punto del mapa que había allí
		var antes := _a_mapa(ancla_pantalla, _centro_obj, _zoom_obj)
		_zoom_obj = nuevo
		var despues := _a_mapa(ancla_pantalla, _centro_obj, _zoom_obj)
		_centro_obj += antes - despues
	else:
		_zoom_obj = nuevo
	_limitar()

func _a_mapa(p: Vector2, centro: Vector2, zoom: float) -> Vector2:
	return centro + (p - _tam_vista() * 0.5) / zoom

func _mover_pantalla(delta_px: Vector2) -> void:
	_centro_obj -= delta_px / _zoom_obj
	_limitar()

func _limitar() -> void:
	var medio := _tam_vista() * 0.5 / _zoom_obj
	var r := _limites.grow(200.0)
	for eje in 2:
		var mn := r.position[eje] + medio[eje]
		var mx := r.end[eje] - medio[eje]
		_centro_obj[eje] = r.get_center()[eje] if mn > mx else clampf(_centro_obj[eje], mn, mx)

# ─────────────────────────── entrada ───────────────────────────

func _seleccionar(id: String) -> void:
	_sel = id
	_btn_viajar.visible = id != ""
	_lbl_sel.text = ""
	if id != "":
		for cp in DatosMapa.cargar().get("checkpoints", []):
			if cp.id == id:
				_lbl_sel.text = "Punto de guardado · " + Mundo.nombre_sala(cp.sala)
	_lienzo.queue_redraw()

func _tocar(pos: Vector2) -> void:
	var mejor := ""
	var d_min := 44.0
	for cp in DatosMapa.cargar().get("checkpoints", []):
		if not Mundo.checkpoints_activados.has(cp.id):
			continue
		var c := _xf * DatosMapa.a_mapa(cp.sala, Vector2(cp.pos[0], cp.pos[1]))
		if c.distance_to(pos) < d_min:
			d_min = c.distance_to(pos)
			mejor = cp.id
	_seleccionar(mejor)

func _gui_input(event: InputEvent) -> void:
	# Táctil: un dedo arrastra, dos pellizcan; un toque sin moverse selecciona.
	if event is InputEventScreenTouch:
		if event.pressed:
			_toques[event.index] = event.position
			_movido = 0.0
			if _toques.size() == 2:
				var v: Array = _toques.values()
				_dist_pellizco = (v[0] as Vector2).distance_to(v[1])
		else:
			if _toques.size() == 1 and _movido < 12.0:
				_tocar(event.position)
			_toques.erase(event.index)
		accept_event()
		return
	if event is InputEventScreenDrag:
		_toques[event.index] = event.position
		_movido += event.relative.length()
		if _toques.size() >= 2:
			var v: Array = _toques.values()
			var d := (v[0] as Vector2).distance_to(v[1])
			if _dist_pellizco > 0.0:
				_zoom_por(d / _dist_pellizco, ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5)
			_dist_pellizco = d
		else:
			_mover_pantalla(event.relative)
		accept_event()
		return
	# Ratón real (los eventos emulados desde el táctil ya se trataron arriba)
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_arrastrando = true
					_movido = 0.0
				else:
					if _arrastrando and _movido < 6.0:
						_tocar(event.position)
					_arrastrando = false
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_zoom_por(1.15, event.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_zoom_por(1.0 / 1.15, event.position)
		accept_event()
	elif event is InputEventMouseMotion and _arrastrando:
		_movido += event.relative.length()
		_mover_pantalla(event.relative)
		accept_event()

func _viajar() -> void:
	if _sel == "":
		return
	var sala := ""
	for cp in DatosMapa.cargar().get("checkpoints", []):
		if cp.id == _sel:
			sala = cp.sala
	var ruta := Mundo.ruta_de(sala)
	if ruta == "":
		return
	var destino := _sel
	cerrar()
	Audio.sfx("puerta_abrir")
	SceneManager.change_scene(ruta, destino, false, "iris")

func _actualizar_textos() -> void:
	var z := DatosMapa.zona_de(Mundo.sala_actual)
	_lbl_zona.text = String(z.get("nombre", "Mapa")).to_upper()
	_lbl_sala.text = Mundo.nombre_sala(Mundo.sala_actual) if Mundo.sala_actual != "" else ""
	_lbl_progreso.text = _resumen()

## «Salas 3/5 · Guardados 2/6 · Umbravia 3/3 · Lumenar 0/2»
func _resumen() -> String:
	var partes: Array[String] = []
	partes.append("Salas %d/%d" % [_contar_visitadas(DatosMapa.salas().keys()), DatosMapa.salas().size()])
	partes.append("Guardados %d/%d" % [Mundo.checkpoints_activados.size(), DatosMapa.cargar().get("checkpoints", []).size()])
	for z in DatosMapa.zonas():
		partes.append("%s %d/%d" % [z.nombre, _contar_visitadas(z.salas), z.salas.size()])
	return "  ·  ".join(partes)

func _contar_visitadas(ids: Array) -> int:
	var n := 0
	for id in ids:
		if Mundo.visitadas.has(id):
			n += 1
	return n

func _process(delta: float) -> void:
	if visible:
		# Se cierra si desaparece el jugador (cambio de escena) o si el menú de pausa toma el control.
		if not is_instance_valid(_hud().get("jugador")) or not _hud().visible:
			cerrar()
			return
		if Pausa.esta_pausado():
			cerrar(false)
			return
		_pulso = fmod(_pulso + delta / 1.2, 1.0)
		if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("mapa"):
			cerrar()
			return
		# teclado / mando: mover y zoom
		var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_physical_key_pressed(KEY_W):
			dir.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			dir.y += 1.0
		if dir != Vector2.ZERO:
			_mover_pantalla(-dir.limit_length(1.0) * VEL_PAN * delta)
		var zf := 0.0
		if Input.is_physical_key_pressed(KEY_EQUAL) or Input.is_physical_key_pressed(KEY_KP_ADD) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
			zf += 1.0
		if Input.is_physical_key_pressed(KEY_MINUS) or Input.is_physical_key_pressed(KEY_KP_SUBTRACT) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
			zf -= 1.0
		if zf != 0.0:
			_zoom_por(pow(2.0, zf * delta * 1.5))
		if Input.is_physical_key_pressed(KEY_C):
			_centrar_en_jugador()
		# suavizado de cámara
		var t := clampf(delta * 12.0, 0.0, 1.0)
		_zoom = lerpf(_zoom, _zoom_obj, t)
		_centro = _centro.lerp(_centro_obj, t)
		_lienzo.queue_redraw()
	elif Input.is_action_just_pressed("mapa"):
		abrir()

func _input(event: InputEvent) -> void:
	# Esc con el mapa abierto: cierra y no deja que Pausa lo reciba.
	if visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		cerrar()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		alternar()

# ─────────────────────────── dibujo ───────────────────────────

func _dibujar_lienzo() -> void:
	var vista := _lienzo.size
	_lienzo.draw_rect(Rect2(Vector2.ZERO, vista), FONDO)
	_xf = Transform2D(0.0, Vector2(_zoom, _zoom), 0.0, (vista * 0.5 - _centro * _zoom).round())
	_rejilla(vista)
	if DatosMapa.cargar().is_empty():
		return
	DibujoMapa.dibujar_grande(_lienzo, _xf, {"cp_sel": _sel, "pulso": _pulso})
	DibujoMapa.nombres_grande(_lienzo, _xf, vista.x)
	_vineta(vista)

## Puntos de rejilla tenues que se mueven con el mapa (dan sensación de desplazamiento).
func _rejilla(vista: Vector2) -> void:
	var paso := 256.0 * _zoom
	while paso < 28.0:
		paso *= 2.0
	var o := Vector2(fposmod(_xf.origin.x, paso), fposmod(_xf.origin.y, paso))
	var c := Color(0.529, 0.682, 0.824, 0.12)
	var y := o.y
	while y < vista.y:
		var x := o.x
		while x < vista.x:
			_lienzo.draw_rect(Rect2(Vector2(x, y).round(), Vector2(2, 2)), c)
			x += paso
		y += paso

## Oscurece los bordes para que la cabecera y el pie se lean sobre el mapa.
func _vineta(vista: Vector2) -> void:
	var alto := 110.0
	for i in 8:
		var a := 0.09 * (1.0 - float(i) / 8.0)
		var h := alto * float(8 - i) / 8.0
		_lienzo.draw_rect(Rect2(0, 0, vista.x, h), Color(FONDO, a))
		_lienzo.draw_rect(Rect2(0, vista.y - h * 0.6, vista.x, h * 0.6), Color(FONDO, a))
