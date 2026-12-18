extends CanvasLayer
## Autoload «Pausa»: menú de pausa (Esc / P / botón táctil) con Reanudar, volúmenes y vibración.
## Solo se puede pausar si hay jugador en la escena y no hay diálogo ni cinemática (entrada_bloqueada).
## Pausa = get_tree().paused; este nodo y su UI funcionan en PROCESS_MODE_ALWAYS.

const TEMA := preload("res://sistemas/ui_tema/tema_aetheria.tres")
const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
const ACCIONES_SOLTAR := ["ui_left", "ui_right", "ui_up", "ui_down", "salto", "ui_accept", "dash",
	"ataque_basico", "habilidad_1", "habilidad_definitiva", "definitiva", "habilidad_2", "interactuar"]
const BUSES_EFECTOS := ["SFX", "Ambience", "UI"]

## Mostrar siempre el botón de pausa (por defecto solo en dispositivos táctiles).
var boton_siempre := false
## El HUD tiene su propio botón de Ajustes: pone esto en false para esconder el «II» de la esquina.
var boton_propio := true

var _jugador: PersonajeBase = null
var _zona: Control
var _boton: Button
var _menu: Control
var _acumulado := 0.0

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()
	_boton.visible = false
	_menu.visible = false

func esta_pausado() -> bool:
	return _menu != null and _menu.visible

## ¿Se puede pausar ahora? (jugador vivo, sin diálogo ni cinemática)
func puede_pausar() -> bool:
	var j := _obtener_jugador()
	return j != null and not j.is_dead and not j.entrada_bloqueada and not DialogueManager.is_active

func _obtener_jugador() -> PersonajeBase:
	if _jugador == null or not is_instance_valid(_jugador) or not _jugador.is_inside_tree():
		_jugador = get_tree().get_first_node_in_group("player") as PersonajeBase
	return _jugador

func _process(delta: float) -> void:
	# Refresco del botón táctil 4 veces por segundo (sin trabajo por frame).
	_acumulado += delta
	if _acumulado < 0.25:
		return
	_acumulado = 0.0
	if esta_pausado():
		# Si el jugador desaparece (cambio de escena) mientras está pausado, se cierra el menú.
		if _obtener_jugador() == null:
			cerrar()
		return
	var tactil := boton_siempre or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_boton.visible = boton_propio and tactil and puede_pausar()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_P):
		if esta_pausado():
			cerrar()
			get_viewport().set_input_as_handled()
		elif puede_pausar():
			abrir()
			get_viewport().set_input_as_handled()

func abrir() -> void:
	if esta_pausado() or not puede_pausar():
		return
	Juice.cancelar_hitstop()
	# Los botones táctiles no reciben su «soltar» con el árbol en pausa: se sueltan aquí.
	for a in ACCIONES_SOLTAR:
		if InputMap.has_action(a):
			Input.action_release(a)
	_sincronizar_ajustes()
	_menu.visible = true
	_boton.visible = false
	get_tree().paused = true
	_foco_reanudar.call_deferred()

func cerrar() -> void:
	if not esta_pausado():
		return
	_menu.visible = false
	get_tree().paused = false

func _foco_reanudar() -> void:
	if _menu.visible:
		(_menu.find_child("Reanudar", true, false) as Button).grab_focus()

# ---------------------------------------------------------------- UI

var _sl_musica: HSlider
var _sl_efectos: HSlider
var _chk_vibracion: CheckButton

func _construir() -> void:
	_zona = Control.new()
	_zona.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zona.theme = TEMA
	_zona.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_zona)
	ZonaSegura.vincular(_zona)

	_boton = Button.new()
	_boton.name = "BotonPausa"
	_boton.text = "II"
	_boton.focus_mode = Control.FOCUS_NONE
	_boton.custom_minimum_size = Vector2(64, 64)
	_boton.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_boton.offset_left = -78.0
	_boton.offset_right = -14.0
	_boton.offset_top = 10.0
	_boton.offset_bottom = 74.0
	_boton.modulate.a = 0.8
	_boton.pressed.connect(abrir)
	_zona.add_child(_boton)

	_menu = Control.new()
	_menu.name = "Menu"
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.theme = TEMA
	_menu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_menu)
	var fondo := ColorRect.new()
	fondo.color = Color(0.016, 0.035, 0.055, 0.7)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(centro)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	centro.add_child(panel)
	var margen := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 28)
	panel.add_child(margen)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	margen.add_child(v)

	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 30)
	v.add_child(titulo)

	var reanudar := Button.new()
	reanudar.name = "Reanudar"
	reanudar.text = "Reanudar"
	reanudar.custom_minimum_size = Vector2(0, 60)
	reanudar.pressed.connect(cerrar)
	v.add_child(reanudar)

	_sl_musica = _fila_slider(v, "Música")
	_sl_musica.value_changed.connect(func(x: float): Audio.set_volumen("Music", x, false))
	_sl_musica.drag_ended.connect(func(_c: bool): Audio.set_volumen("Music", _sl_musica.value))
	_sl_efectos = _fila_slider(v, "Efectos")
	_sl_efectos.value_changed.connect(func(x: float):
		for b in BUSES_EFECTOS: Audio.set_volumen(b, x, false))
	_sl_efectos.drag_ended.connect(func(_c: bool):
		for b in BUSES_EFECTOS: Audio.set_volumen(b, _sl_efectos.value))

	_chk_vibracion = CheckButton.new()
	_chk_vibracion.text = "Vibración"
	_chk_vibracion.custom_minimum_size = Vector2(0, 48)
	_chk_vibracion.toggled.connect(func(on: bool): Juice.set_vibracion(on))
	v.add_child(_chk_vibracion)

func _fila_slider(padre: Control, texto: String) -> HSlider:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	padre.add_child(fila)
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size = Vector2(110, 0)
	fila.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 40)
	fila.add_child(s)
	return s

func _sincronizar_ajustes() -> void:
	_sl_musica.set_value_no_signal(Audio.get_volumen("Music"))
	_sl_efectos.set_value_no_signal(Audio.get_volumen("SFX"))
	_chk_vibracion.set_pressed_no_signal(Juice.vibracion_activa)
