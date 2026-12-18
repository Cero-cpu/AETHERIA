class_name HudUtil
extends RefCounted
## Constantes y constructores de controles compartidos por los módulos del HUD.

const TEMA := "res://sistemas/ui_tema/tema_aetheria.tres"
## Los paneles del pack son opacos: alfa que tenía el HUD anterior (se aplica con self_modulate).
const ALFA_PANEL := 0.8
const SEG_ATENUAR := 5.0 ## tras estos segundos, objetivo e indicación se vuelven semitransparentes
const ALFA_ATENUADO := 0.45
const UI_JEFE := "res://assets/ui/jefe/"
const ANCHO_JEFE := 560.0
const MARGEN_JEFE := 14.0 ## separación de la barra de la jefa con el borde inferior
const HALO_DORADO := "res://assets/cap1/efectos/halo_dorado_64.png"
const HALO_VIOLETA := "res://assets/cap1/efectos/halo_violeta_64.png"
const COLOR_TEXTO := Color(0.933, 0.965, 0.996, 1.0)
const COLOR_DORADO := Color(0.96, 0.8, 0.38, 1.0)
const COLOR_TEAL := Color(0.3, 0.88, 0.8, 1.0)


## Panel del pack (9-slice del tema). variacion: "", "CajaDorada", "CajaTooltip", "CajaCinta"...
static func panel(variacion := "", alfa := ALFA_PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	if variacion != "":
		p.theme_type_variation = variacion
	p.self_modulate = Color(1, 1, 1, alfa)   # solo el fondo; los hijos y los tweens de modulate no se ven afectados
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func label(texto := "", tam := 18, color := COLOR_TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", tam)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func icono(ruta: String, lado := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = HudArte.tex_ui(ruta)
	t.stretch_mode = TextureRect.STRETCH_KEEP
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lado > 0.0:
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(lado, lado)
		t.stretch_mode = TextureRect.STRETCH_SCALE
	return t
