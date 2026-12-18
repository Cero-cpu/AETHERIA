class_name BarraHud
extends Control
## Barra con sprites: marco 9-slice + "eco" dorado de dano + relleno (TextureProgressBar). escala 2 = pack x2, 1 = pack nativo.

var _fill: TextureProgressBar
var _eco: TextureProgressBar
var _tween: Tween

func _init(ancho: float, alto: float, tipo: String, escala := 2) -> void:
	custom_minimum_size = Vector2(ancho, alto)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dir := "barras/x2/" if escala == 2 else "barras/"
	var marco := NinePatchRect.new()
	marco.texture = HudArte.tex_ui(dir + "barra_marco.png")
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.patch_margin_left = 8 * escala
	marco.patch_margin_right = 8 * escala
	marco.patch_margin_top = 4 * escala
	marco.patch_margin_bottom = 4 * escala
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(marco)
	_eco = _relleno(dir + "barra_relleno_oro.png", escala)
	_fill = _relleno(dir + "barra_relleno_%s.png" % tipo, escala)
	_eco.modulate.a = 0.85

func _relleno(ruta: String, escala: int) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_progress = HudArte.tex_ui(ruta)
	b.nine_patch_stretch = true
	b.stretch_margin_left = 5 * escala
	b.stretch_margin_right = 5 * escala
	b.max_value = 1.0
	b.step = 0.001
	b.value = 1.0
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.offset_left = 2 * escala
	b.offset_right = -2 * escala
	b.offset_top = 3 * escala
	b.offset_bottom = -3 * escala
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(b)
	return b

func poner(f: float, animar := true) -> void:
	f = clampf(f, 0.0, 1.0)
	if _tween and _tween.is_valid():
		_tween.kill()
	if f < _fill.value and animar and is_inside_tree():
		_tween = create_tween()
		_tween.tween_interval(0.25)
		_tween.tween_property(_eco, "value", f, 0.4)
	else:
		_eco.value = f
	_fill.value = f
