class_name HudConvergencia
extends HudModulo
## Carga de la Convergencia: título «LUZ DE LUMENAR» y una fila de orbes que se encienden.

var panel: PanelContainer
var lbl: Label
var fila: HBoxContainer
var orbes: Array[Control] = []
var actual := 0


func construir(caja: VBoxContainer) -> void:
	panel = HudUtil.panel()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.visible = false
	caja.add_child(panel)
	var hc := HBoxContainer.new()
	hc.add_theme_constant_override("separation", 18)
	hc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hc)
	lbl = HudUtil.label("LUZ DE LUMENAR", 18, Color(0.678, 0.816, 0.973))
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hc.add_child(lbl)
	fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hc.add_child(fila)


func ocultar() -> void:
	panel.visible = false
	actual = 0


func mostrar(valor: int, total: int) -> void:
	total = maxi(total, 1)
	valor = clampi(valor, 0, total)
	lbl.text = "LUZ DE LUMENAR  %d / %d" % [valor, total]
	if orbes.size() != total:
		_reconstruir(total)
	for i in orbes.size():
		var lleno := i < valor
		var halo: TextureRect = orbes[i].get_node("Halo")
		var anillo: TextureRect = orbes[i].get_node("Anillo")
		halo.modulate = Color(2.4, 2.0, 2.6, 1) if lleno else Color(0.224, 0.345, 0.478, 0.0)
		anillo.texture = HudArte.tex_ui("marcos_retrato/x2/marco_retrato_circular_%s.png" % ("dorado" if lleno else "violeta"))
		if lleno and i >= actual:
			orbes[i].pivot_offset = orbes[i].custom_minimum_size * 0.5
			orbes[i].scale = Vector2(1.5, 1.5)
			h.create_tween().tween_property(orbes[i], "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	actual = valor
	panel.visible = true


func _reconstruir(total: int) -> void:
	for o in orbes:
		o.queue_free()
	orbes.clear()
	actual = 0
	for i in total:
		var o := Control.new()
		o.custom_minimum_size = Vector2(64, 64)
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var anillo := HudUtil.icono("marcos_retrato/x2/marco_retrato_circular_violeta.png")
		anillo.name = "Anillo"
		anillo.set_anchors_preset(Control.PRESET_FULL_RECT)
		o.add_child(anillo)
		var halo := TextureRect.new()
		halo.name = "Halo"
		halo.texture = load(HudUtil.HALO_VIOLETA)
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.stretch_mode = TextureRect.STRETCH_SCALE
		halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		halo.set_anchors_preset(Control.PRESET_FULL_RECT)
		halo.offset_left = -6
		halo.offset_top = -6
		halo.offset_right = 6
		halo.offset_bottom = 6
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.add_child(halo)
		fila.add_child(o)
		orbes.append(o)
