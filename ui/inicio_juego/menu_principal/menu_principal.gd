extends Control
## Menú principal: Continuar / Nueva partida / Salir. Construido por código con el tema de AETHERIA.
## Táctil y teclado/mando (foco en el primer botón activo).

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
const TEMA := "res://sistemas/ui_tema/tema_aetheria.tres"
const DORADO := Color("#F5CC61")
const ALTO_BOTON := 72.0
const ANCHO_BOTON := 360.0

var _btn_continuar: Button
var _btn_nueva: Button
var _lbl_resumen: Label
var _confirmacion: Control
var _btn_si: Button
var _btn_no: Button
var _hay := false
var _incompatible := false
var _ocupado := false

func _ready() -> void:
	theme = load(TEMA)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(Hud):
		Hud.desactivar()
	Mundo.sala_actual = ""           # fuera de salas
	Audio.musica("menu", 1.0)
	var r := Partida.resumen()
	_hay = Partida.hay_partida()
	_incompatible = r.incompatible
	_construir(r)
	if not _btn_continuar.disabled:
		_btn_continuar.grab_focus()
	else:
		_btn_nueva.grab_focus()

func _construir(r: Dictionary) -> void:
	var fondo := ColorRect.new()
	fondo.color = Color("#120C24")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var seguro := Control.new()
	seguro.set_anchors_preset(Control.PRESET_FULL_RECT)
	seguro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(seguro)
	ZonaSegura.vincular(seguro)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	seguro.add_child(centro)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(col)

	var titulo := Label.new()
	titulo.text = "AETHERIA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 84)
	titulo.add_theme_color_override("font_color", DORADO)
	titulo.add_theme_color_override("font_outline_color", Color("#2A1B4A"))
	titulo.add_theme_constant_override("outline_size", 10)
	col.add_child(titulo)
	var sub := Label.new()
	sub.text = "Capítulo 1"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color("#B9A8E8"))
	col.add_child(sub)
	col.add_child(_espacio(18))

	_btn_continuar = _boton("Continuar")
	_btn_continuar.disabled = not _hay
	_btn_continuar.pressed.connect(_on_continuar)
	col.add_child(_btn_continuar)

	_lbl_resumen = Label.new()
	_lbl_resumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_resumen.add_theme_font_size_override("font_size", 18)
	_lbl_resumen.add_theme_color_override("font_color", Color("#CFC3F2"))
	_lbl_resumen.custom_minimum_size.y = 26
	if _incompatible:
		_lbl_resumen.text = "Partida de una versión más nueva"
		_lbl_resumen.add_theme_color_override("font_color", Color("#E88A8A"))
	elif _hay:
		_lbl_resumen.text = "%s · %s" % [r.sala_nombre, _formato_tiempo(r.tiempo)]
	col.add_child(_lbl_resumen)

	_btn_nueva = _boton("Nueva partida")
	_btn_nueva.pressed.connect(_on_nueva)
	col.add_child(_btn_nueva)

	if not OS.has_feature("mobile"):
		var salir := _boton("Salir")
		salir.pressed.connect(func(): get_tree().quit())
		col.add_child(salir)

	_construir_confirmacion(seguro)

func _construir_confirmacion(padre: Control) -> void:
	_confirmacion = Control.new()
	_confirmacion.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirmacion.visible = false
	padre.add_child(_confirmacion)
	var vel := ColorRect.new()
	vel.color = Color(0, 0, 0, 0.7)
	vel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirmacion.add_child(vel)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirmacion.add_child(centro)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"PanelInterior"
	centro.add_child(panel)
	var marg := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		marg.add_theme_constant_override("margin_" + lado, 28)
	panel.add_child(marg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	marg.add_child(v)
	var msg := Label.new()
	msg.text = "Se perderá la partida guardada.\n¿Continuar?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 24)
	v.add_child(msg)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(fila)
	_btn_no = _boton("Cancelar", 200)
	_btn_no.pressed.connect(_cerrar_confirmacion)
	fila.add_child(_btn_no)
	_btn_si = _boton("Empezar de nuevo", 280)
	_btn_si.theme_type_variation = &"BotonPeligro"
	_btn_si.pressed.connect(_empezar)
	fila.add_child(_btn_si)

func _boton(texto: String, ancho := ANCHO_BOTON) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, ALTO_BOTON)
	b.add_theme_font_size_override("font_size", 28)
	b.focus_mode = Control.FOCUS_ALL
	return b

func _espacio(alto: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = alto
	return c

func _formato_tiempo(seg: float) -> String:
	var s := int(seg)
	return "%d:%02d:%02d" % [int(s / 3600.0), int(s / 60.0) % 60, s % 60]

func _on_continuar() -> void:
	if _ocupado:
		return
	_ocupado = true
	if not Partida.continuar():
		_ocupado = false
		_lbl_resumen.text = "No se pudo leer la partida"
		_btn_continuar.disabled = true

func _on_nueva() -> void:
	if _ocupado:
		return
	if _hay or _incompatible:
		_confirmacion.visible = true
		_btn_no.grab_focus()
	else:
		_empezar()

func _cerrar_confirmacion() -> void:
	_confirmacion.visible = false
	_btn_nueva.grab_focus()

func _empezar() -> void:
	if _ocupado:
		return
	_ocupado = true
	_confirmacion.visible = false
	Partida.nueva_partida()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _confirmacion != null and _confirmacion.visible:
			_cerrar_confirmacion()
		else:
			get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _confirmacion != null and _confirmacion.visible:
		_cerrar_confirmacion()
		get_viewport().set_input_as_handled()
