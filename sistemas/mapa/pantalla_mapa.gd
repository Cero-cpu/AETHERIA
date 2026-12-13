class_name PantallaMapa
extends Control
## Pantalla de mapa a pantalla completa. Pausa el juego mientras está abierta (process_mode = ALWAYS).
## Teclas: acción "mapa" (M, Tab) alterna; ui_cancel / Esc cierra. En Android, «atrás» abre o cierra.

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
const COLOR_TEXTO := Color(0.95, 0.93, 1.0)
const COLOR_DORADO := Color(0.96, 0.8, 0.38)

var _lienzo: Control
var _lbl_sala: Label
var _zona: Control
var _botones_ocultos := false
var _pulso := 0.0
var _xf := Transform2D.IDENTITY
var _sel := ""
var _btn_viajar: Button
var _lbl_sel: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_zona = Control.new()
	_zona.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zona)
	ZonaSegura.vincular(_zona)
	_lienzo = Control.new()
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.offset_top = 70
	_lienzo.offset_bottom = -64
	_lienzo.offset_left = 16
	_lienzo.offset_right = -16
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar_lienzo)
	_zona.add_child(_lienzo)
	_lbl_sala = Label.new()
	_lbl_sala.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_lbl_sala.offset_top = 14
	_lbl_sala.offset_left = 90
	_lbl_sala.offset_right = -90
	_lbl_sala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sala.add_theme_font_size_override("font_size", 28)
	_lbl_sala.add_theme_color_override("font_color", COLOR_DORADO)
	_lbl_sala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zona.add_child(_lbl_sala)
	var cerrar_b := Button.new()
	cerrar_b.text = "Cerrar"
	cerrar_b.custom_minimum_size = Vector2(110, 64)
	cerrar_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cerrar_b.offset_left = -126
	cerrar_b.offset_right = -14
	cerrar_b.offset_top = 8
	cerrar_b.offset_bottom = 72
	cerrar_b.focus_mode = Control.FOCUS_NONE
	cerrar_b.add_theme_font_size_override("font_size", 22)
	cerrar_b.pressed.connect(cerrar)
	_zona.add_child(cerrar_b)
	_zona.add_child(_crear_leyenda())
	_lbl_sel = Label.new()
	_lbl_sel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_sel.offset_top = -152
	_lbl_sel.offset_bottom = -118
	_lbl_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sel.add_theme_font_size_override("font_size", 20)
	_lbl_sel.add_theme_color_override("font_color", COLOR_DORADO)
	_lbl_sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zona.add_child(_lbl_sel)
	_btn_viajar = Button.new()
	_btn_viajar.text = "Viajar aquí"
	_btn_viajar.custom_minimum_size = Vector2(200, 56)
	_btn_viajar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_btn_viajar.offset_left = -100
	_btn_viajar.offset_right = 100
	_btn_viajar.offset_top = -108
	_btn_viajar.offset_bottom = -52
	_btn_viajar.focus_mode = Control.FOCUS_NONE
	_btn_viajar.add_theme_font_size_override("font_size", 22)
	_btn_viajar.visible = false
	_btn_viajar.pressed.connect(_viajar)
	_zona.add_child(_btn_viajar)

func _crear_leyenda() -> Control:
	var l := Label.new()
	l.text = "Dorado: sala actual   Teal: puertas   Rombo dorado: toca para viajar   Punteado ?: sin explorar   Punto blanco: tú"
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -48
	l.offset_bottom = -12
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.75, 0.72, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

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
	_actualizar_titulo()
	_seleccionar("")
	visible = true
	get_tree().paused = true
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

func _seleccionar(id: String) -> void:
	_sel = id
	_btn_viajar.visible = id != ""
	_lbl_sel.text = ""
	if id != "":
		for cp in DatosMapa.cargar().get("checkpoints", []):
			if cp.id == id:
				_lbl_sel.text = "Punto de guardado · " + Mundo.nombre_sala(cp.sala)
	_lienzo.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	else:
		return
	pos -= _lienzo.global_position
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
	SceneManager.change_scene(ruta, destino)

func _actualizar_titulo() -> void:
	_lbl_sala.text = Mundo.nombre_sala(Mundo.sala_actual) if Mundo.sala_actual != "" else "Mapa"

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
		_lienzo.queue_redraw()
		if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("mapa"):
			cerrar()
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

func _dibujar_lienzo() -> void:
	var datos := DatosMapa.cargar()
	if datos.is_empty():
		return
	# Encuadre: salas visitadas y sus vecinas por puerta.
	var ids := {}
	for s in Mundo.visitadas:
		ids[s] = true
	for p in datos.get("puertas", []):
		if Mundo.visitadas.has(p.sala):
			ids[p.hacia] = true
	var caja := Rect2()
	var primero := true
	for s in ids:
		if not DatosMapa.salas().has(s):
			continue
		var r := DatosMapa.rect_mapa(s)
		caja = r if primero else caja.merge(r)
		primero = false
	if primero:
		return
	var area := Rect2(Vector2(20, 24), _lienzo.size - Vector2(40, 48))
	var k := minf(area.size.x / maxf(caja.size.x, 1.0), area.size.y / maxf(caja.size.y, 1.0))
	k = minf(k, 0.5)
	var origen := area.get_center() - caja.get_center() * k
	var xf := Transform2D(0.0, Vector2(k, k), 0.0, origen)
	_xf = xf
	DibujoMapa.dibujar(_lienzo, xf, {"cp_tam": 10.0, "cp_sel": _sel, "pulso": _pulso, "fuente": ThemeDB.fallback_font, "tam_fuente": 20, "etiquetas": true, "ancho_vista": _lienzo.size.x})

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.09, 0.96), true)
