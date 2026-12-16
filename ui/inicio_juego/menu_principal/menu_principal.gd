extends Control
## Menú principal: Continuar / Nueva partida / Opciones / Logros / Extras / Salir. Construido por código con el tema de VELMORPH.
## Táctil y teclado/mando (foco en el primer botón activo).

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
const TEMA := "res://sistemas/ui_tema/tema_aetheria.tres"
const DORADO := Color("#F5CC61")
const TEX_EMBLEMA: Texture2D = preload("res://assets/menu/carmesi/emblema_v.png")
const SHADER_CARMESI: Shader = preload("res://ui/inicio_juego/menu_principal/mapa_carmesi.gdshader")
const ESCALA_EMBLEMA := 1.6
const C_TEXTO := Color("#CFC6C8")
const C_CONTORNO := Color("#120206")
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
var _col: VBoxContainer
var _opciones: MenuOpciones
var _origen: Button              # botón que abrió la pantalla secundaria (recupera el foco al volver)

func _ready() -> void:
	theme = load(TEMA)
	MenuOpciones.aplicar_video_guardado()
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
	add_child(FondoMistico.new())   # abismo marino mágico animado (fondo_mistico.gd)
	var tinte := ColorRect.new()    # lo pasa a la rampa carmesí de la referencia del menú
	tinte.name = "TinteCarmesi"
	tinte.set_anchors_preset(Control.PRESET_FULL_RECT)
	tinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_CARMESI
	tinte.material = mat
	add_child(tinte)
	var seguro := Control.new()
	seguro.set_anchors_preset(Control.PRESET_FULL_RECT)
	seguro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(seguro)
	ZonaSegura.vincular(seguro)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	seguro.add_child(centro)
	_col = VBoxContainer.new()
	var col := _col
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(col)

	# emblema (V con sombrero de bruja) sobre el sigilo carmesí
	var tam_emblema := TEX_EMBLEMA.get_size() * ESCALA_EMBLEMA
	var bloque := Control.new()
	bloque.custom_minimum_size = Vector2(tam_emblema.x, tam_emblema.y + 6.0)
	bloque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sello := OrnamentoMenu.new("sello")
	sello.set_anchors_preset(Control.PRESET_CENTER)
	bloque.add_child(sello)
	var emblema := TextureRect.new()
	emblema.texture = TEX_EMBLEMA
	emblema.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblema.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblema.set_anchors_preset(Control.PRESET_FULL_RECT)
	emblema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloque.add_child(emblema)
	col.add_child(_centrado(bloque))
	col.add_child(_espacio(10))
	col.add_child(_centrado(OrnamentoMenu.new("base")))
	col.add_child(_espacio(18))

	_btn_continuar = _boton_texto("Continuar")
	_btn_continuar.disabled = not _hay
	_btn_continuar.pressed.connect(_on_continuar)
	col.add_child(_btn_continuar)

	_lbl_resumen = Label.new()
	_lbl_resumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_resumen.add_theme_font_size_override("font_size", 15)
	_lbl_resumen.add_theme_color_override("font_outline_color", C_CONTORNO)
	_lbl_resumen.add_theme_constant_override("outline_size", 4)
	_lbl_resumen.add_theme_color_override("font_color", Color("#B08A90"))
	_lbl_resumen.custom_minimum_size.y = 20
	if _incompatible:
		_lbl_resumen.text = "Partida de una versión más nueva"
		_lbl_resumen.add_theme_color_override("font_color", Color("#E88A8A"))
	elif _hay:
		_lbl_resumen.text = "%s · %s" % [r.sala_nombre, _formato_tiempo(r.tiempo)]
	col.add_child(_lbl_resumen)

	_btn_nueva = _boton_texto("Nueva partida")
	_btn_nueva.pressed.connect(_on_nueva)
	col.add_child(_btn_nueva)

	for d in [["Opciones", "opciones"], ["Logros", "logros"], ["Extras", "extras"]]:
		var b := _boton_texto(d[0])
		b.pressed.connect(_abrir_pantalla.bind(d[1], b))
		col.add_child(b)

	if not OS.has_feature("mobile"):
		var salir := _boton_texto("Salir")
		salir.pressed.connect(func(): get_tree().quit())
		col.add_child(salir)

	_opciones = MenuOpciones.new(_boton_texto)
	_opciones.visible = false
	_opciones.cerrado.connect(_cerrar_pantalla)
	seguro.add_child(_opciones)
	_construir_confirmacion(seguro)
	# aparición suave: el menú entra desde negro mientras el fondo ya se mueve
	var velo := ColorRect.new()
	velo.color = Color.BLACK
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	col.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(velo, "color:a", 0.0, 1.6)
	tw.tween_callback(velo.queue_free)
	tw.parallel().tween_property(col, "modulate:a", 1.0, 1.4).set_delay(0.6)

## Opción del menú sin caja: texto que se ilumina en dorado y muestra rombos a los lados al seleccionarla.
func _boton_texto(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ANCHO_BOTON, 44)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 28)
	for estado in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", C_TEXTO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.42, 0.44, 0.6))
	b.add_theme_color_override("font_outline_color", C_CONTORNO)
	b.add_theme_constant_override("outline_size", 6)
	var marco := OrnamentoMenu.new("marco")   # caja roja de la opción elegida (detrás del texto)
	marco.visible = false
	marco.show_behind_parent = true
	b.add_child(marco)
	var rombos: Array[Control] = [marco]
	for lado in [-1, 1]:
		var r := OrnamentoMenu.new("marcador", lado > 0)   # el derecho mira hacia el texto (izquierda)
		r.size = r.custom_minimum_size
		r.visible = false
		r.set_meta("lado", lado)
		b.add_child(r)
		rombos.append(r)
	var colocar := func():
		var ancho := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		var ancho_marco := ancho + 90.0
		marco.size = Vector2(ancho_marco, b.size.y + 6.0)
		marco.position = (Vector2((b.size.x - ancho_marco) * 0.5, -3.0)).floor()
		for r in rombos:
			if r == marco:
				continue
			var rs := r.size
			var lado: int = r.get_meta("lado")
			r.position = (Vector2(b.size.x * 0.5 + lado * (ancho_marco * 0.5 + 22.0) - rs.x * 0.5, (b.size.y - rs.y) * 0.5)).floor()
	b.resized.connect(colocar)
	b.focus_entered.connect(func():
		colocar.call()
		for r in rombos:
			r.visible = true)
	b.focus_exited.connect(func():
		for r in rombos:
			r.visible = false)
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	return b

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

## Envuelve un control de ancho fijo para centrarlo dentro de la columna.
func _centrado(c: Control) -> Control:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc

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

## Pantalla secundaria (Opciones, Logros, Extras): el menú se desvanece y entra la pantalla.
func _abrir_pantalla(pagina: String, origen: Button) -> void:
	if _ocupado:
		return
	_origen = origen
	Audio.sfx("ui_clic")
	_col.visible = false
	_opciones.visible = true
	_opciones.modulate.a = 0.0
	create_tween().tween_property(_opciones, "modulate:a", 1.0, 0.25)
	_opciones.abrir(pagina)

func _cerrar_pantalla() -> void:
	_opciones.visible = false
	_col.visible = true
	_col.modulate.a = 0.0
	create_tween().tween_property(_col, "modulate:a", 1.0, 0.25)
	if is_instance_valid(_origen):
		_origen.grab_focus()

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
		elif _opciones != null and _opciones.visible:
			_opciones.atras()
		else:
			get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _confirmacion != null and _confirmacion.visible:
		_cerrar_confirmacion()
		get_viewport().set_input_as_handled()
