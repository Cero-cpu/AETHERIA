class_name TituloCine
extends CanvasLayer
## Títulos de cine creados por código (sin .tscn): tarjeta de capítulo y rótulo de zona.
##   await TituloCine.capitulo(1, "El despertar del Velo").terminado
##   TituloCine.zona("Lumenar")
## Van en la capa 9 (bajo los diálogos, capa 10) y no capturan el ratón.

signal terminado

const FUENTE: Font = preload("res://assets/fuentes/PixelifySans.ttf")
const SEPARADOR: Texture2D = preload("res://assets/ui/decoracion/x2/separador_ornamental.png")
const INDIGO := Color("#140c29")
const VIOLETA := Color("#8c47d9")
const LAVANDA := Color("#a48cf0")
const DORADO := Color("#f5cc61")
const TEAL := Color("#4de0cc")

## Rótulo de zona en curso (para no apilar dos a la vez).
static var _zona_activa: TituloCine = null

var _modo := "capitulo"
var _num := 1
var _titulo := ""
var _sub := ""

## Tarjeta de capítulo: pantalla casi negra, «CAPÍTULO N» que abre su separación, título dorado y línea ornamental.
## Devuelve el nodo; se puede esperar con `await ....terminado`.
static func capitulo(num: int, titulo: String, sub := "") -> TituloCine:
	var t := TituloCine.new()
	t._modo = "capitulo"
	t._num = num
	t._titulo = titulo
	t._sub = sub
	return _montar(t)

## Rótulo discreto de zona, abajo al centro, con fundido y línea.
static func zona(nombre: String) -> TituloCine:
	if is_instance_valid(_zona_activa):
		_zona_activa.queue_free()
	var t := TituloCine.new()
	t._modo = "zona"
	t._titulo = nombre
	_zona_activa = t
	return _montar(t)

static func _montar(t: TituloCine) -> TituloCine:
	var arbol := Engine.get_main_loop() as SceneTree
	arbol.root.add_child.call_deferred(t)
	return t

func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _modo == "capitulo":
		_tarjeta_capitulo()
	else:
		_rotulo_zona()

func _exit_tree() -> void:
	if _zona_activa == self:
		_zona_activa = null

# ---------------------------------------------------------------- piezas

func _etiqueta(texto: String, tam: int, color: Color, fuente: Font = FUENTE) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INDIGO)
	l.add_theme_constant_override("outline_size", maxi(tam / 8, 3))
	return l

func _linea() -> TextureRect:
	var r := TextureRect.new()
	r.texture = SEPARADOR
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = SEPARADOR.get_size()
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.pivot_offset = SEPARADOR.get_size() * 0.5
	return r

func _tarjeta_capitulo() -> void:
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(INDIGO.r * 0.3, INDIGO.g * 0.3, INDIGO.b * 0.3, 0.0)   # casi negro
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 14)
	add_child(caja)

	# «CAPÍTULO 1»: separación de letras amplia que se cierra despacio.
	var fv := FontVariation.new()
	fv.base_font = FUENTE
	fv.spacing_glyph = 16
	var cap := _etiqueta("CAPÍTULO %d" % _num, 22, LAVANDA, fv)
	var tit := _etiqueta(_titulo.to_upper(), 62, DORADO)
	tit.add_theme_color_override("font_shadow_color", Color(VIOLETA, 0.55))
	tit.add_theme_constant_override("shadow_offset_y", 4)
	var linea := _linea()
	caja.add_child(cap)
	caja.add_child(tit)
	caja.add_child(linea)
	var sub: Label = null
	if _sub != "":
		sub = _etiqueta(_sub, 22, LAVANDA)
		caja.add_child(sub)
	cap.modulate.a = 0.0
	tit.modulate.a = 0.0
	linea.modulate.a = 0.0
	linea.scale = Vector2(0.1, 1.0)
	if sub:
		sub.modulate.a = 0.0

	Audio.sfx("sello_astral", -8.0, 0.0)
	var t := create_tween()
	t.tween_property(fondo, "color:a", 0.94, 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.3)
	# 1. «CAPÍTULO N» aparece mientras las letras se juntan
	t.tween_property(cap, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(fv, "spacing_glyph", 4, 2.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# 2. el título dorado entra con un leve ascenso
	t.parallel().tween_property(tit, "modulate:a", 1.0, 1.2).set_delay(0.7).set_trans(Tween.TRANS_SINE)
	# 3. la línea se abre desde el centro
	t.parallel().tween_property(linea, "modulate:a", 1.0, 0.6).set_delay(1.3)
	t.parallel().tween_property(linea, "scale:x", 1.0, 1.2).set_delay(1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if sub:
		t.parallel().tween_property(sub, "modulate:a", 1.0, 1.0).set_delay(1.8)
	t.tween_interval(2.3)
	# 4. todo se apaga, el fondo al final
	t.tween_property(caja, "modulate:a", 0.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(fondo, "color:a", 0.0, 0.7)
	t.tween_callback(_acabar)

func _rotulo_zona() -> void:
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_END
	caja.offset_bottom = -92   # sobre el borde inferior, lejos de la barra de cine
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 2)
	add_child(caja)
	var fv := FontVariation.new()
	fv.base_font = FUENTE
	fv.spacing_glyph = 10
	var nom := _etiqueta(_titulo.to_upper(), 34, Color("#efe9ff"), fv)
	nom.add_theme_color_override("font_shadow_color", Color(VIOLETA, 0.6))
	nom.add_theme_constant_override("shadow_offset_y", 3)
	var linea := _linea()
	caja.add_child(nom)
	caja.add_child(linea)
	nom.modulate.a = 0.0
	linea.modulate.a = 0.0
	linea.scale = Vector2(0.2, 1.0)

	Audio.sfx("hechizo", -20.0, 0.0)
	var t := create_tween()
	t.tween_property(nom, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(fv, "spacing_glyph", 4, 2.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(linea, "modulate:a", 1.0, 0.8).set_delay(0.3)
	t.parallel().tween_property(linea, "scale:x", 1.0, 1.1).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.0)
	t.tween_property(caja, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(_acabar)

func _acabar() -> void:
	terminado.emit()
	queue_free()
