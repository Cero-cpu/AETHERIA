class_name HudArte
extends RefCounted
## Acceso a los sprites del HUD (assets/ui/hud, PixelLab) y colores de texto. Todo el aspecto sale de PNG.

const RUTA := "res://assets/ui/hud/"
const UI := "res://assets/ui/"
const DORADO := Color(0.96, 0.8, 0.38, 1.0)
const DORADO_APAGADO := Color(0.5, 0.42, 0.26, 1.0)
const TEAL := Color(0.3, 0.88, 0.8, 1.0)
const TEXTO := Color(0.933, 0.965, 0.996, 1.0)

static func tex(nombre: String) -> Texture2D:
	return load(RUTA + nombre + ".png") as Texture2D

static func tex_ui(ruta: String) -> Texture2D:
	return load(UI + ruta) as Texture2D

## TextureRect de un sprite del HUD que llena su padre (no captura el raton).
static func sprite(nombre: String, completo := true) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(nombre)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if completo:
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
	return t

## Sector radial (TextureProgressBar en sentido horario) con un sprite: barrido de enfriamiento o anillo de carga.
static func radial(nombre: String, tinte := Color.WHITE) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_progress = tex(nombre)
	b.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	b.nine_patch_stretch = false
	b.max_value = 1.0
	b.step = 0.001
	b.tint_progress = tinte
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

## Escala un radial para que cubra `lado` px (el TextureProgressBar dibuja la textura a su tamano natural).
static func ajustar_radial(b: TextureProgressBar, lado: Vector2) -> void:
	b.scale = lado / b.texture_progress.get_size()
