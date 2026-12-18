class_name MarcoMinimapa
extends Control
## Minimapa redondo: el fondo circular (sprite) recorta al mapa (clip_children) y el aro dorado (sprite) va encima.

var minimapa: Minimapa

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Minimapa.TAM
	var fondo := HudArte.sprite("fondo_circular")
	fondo.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(fondo)
	minimapa = Minimapa.new()
	minimapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.add_child(minimapa)
	add_child(HudArte.sprite("aro_dorado"))
	minimapa.visibility_changed.connect(func() -> void: visible = minimapa.visible)
