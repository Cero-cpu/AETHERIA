class_name RetratoCircular
extends Control
## Retrato recortado en circulo (shader de mascara) entre un fondo y un aro dorado, ambos sprites.

const MASCARA := preload("res://sistemas/hud/jugador/mascara_circular.gdshader")

func _init(tex: Texture2D, lado: float) -> void:
	custom_minimum_size = Vector2(lado, lado)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(HudArte.sprite("fondo_circular"))
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 3
	t.offset_top = 3
	t.offset_right = -3
	t.offset_bottom = -3
	var m := ShaderMaterial.new()
	m.shader = MASCARA
	t.material = m
	add_child(t)
	add_child(HudArte.sprite("aro_dorado"))
