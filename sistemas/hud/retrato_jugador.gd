class_name RetratoJugador
extends PanelContainer
## Arriba a la izquierda (estilo Genshin): retrato circular dorado, nombre, vida, energia fina y contador de ingredientes.

const RETRATO := "res://sistemas/dialogue_system/portraits/Vespera/seria.png"
const ANCHO_BARRA := 150.0

var _vida: BarraHud
var _energia: BarraHud
var _txt_vida: Label
var _txt_gemas: Label
var _en := 1.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	self_modulate = Color(1, 1, 1, 0.8)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fila)
	fila.add_child(RetratoCircular.new(load(RETRATO) as Texture2D, 62.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(col)
	var nombre := HBoxContainer.new()
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nombre)
	nombre.add_child(_etiqueta("VESPERA", 13, HudArte.DORADO, true))
	_txt_vida = _etiqueta("", 12, HudArte.TEXTO)
	nombre.add_child(_txt_vida)
	_vida = BarraHud.new(ANCHO_BARRA, 22.0, "vida", 2)
	col.add_child(_vida)
	_energia = BarraHud.new(ANCHO_BARRA, 11.0, "mana", 1)
	col.add_child(_energia)
	var gemas := HBoxContainer.new()
	gemas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gemas.add_theme_constant_override("separation", 6)
	col.add_child(gemas)
	var ic := TextureRect.new()
	ic.texture = HudArte.tex_ui("iconos/x2/icono_gema.png")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_SCALE
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.custom_minimum_size = Vector2(16, 16)
	gemas.add_child(ic)
	_txt_gemas = _etiqueta("x 0", 13, HudArte.TEAL)
	gemas.add_child(_txt_gemas)

func _process(_delta: float) -> void:
	var e := 1.0 - ConsultaAccion.fraccion(self, "habilidad_definitiva")
	if not is_equal_approx(e, _en):
		_en = e
		_energia.poner(e, false)

func poner_vida(v: float, m: float) -> void:
	_vida.poner(v / maxf(m, 1.0))
	_txt_vida.text = "%d / %d" % [roundi(v), roundi(m)]

func poner_gemas(n: int) -> void:
	_txt_gemas.text = "x %d" % n

func _etiqueta(t: String, tam: int, col: Color, expandir := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expandir:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
