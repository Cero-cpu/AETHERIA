class_name HudObjetivoVista
extends RefCounted
## Construcción del panel de objetivo (parte estática de HudObjetivo).


static func construir(o: HudObjetivo, contenido: Control) -> void:
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	caja.offset_top = 8
	caja.add_theme_constant_override("separation", 4)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.add_child(caja)
	# Objetivo: cinta con el título + panel dorado
	var vobj := VBoxContainer.new()
	vobj.add_theme_constant_override("separation", -4)
	vobj.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vobj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vobj.visible = false
	caja.add_child(vobj)
	var cinta := HudUtil.panel("CajaCinta", 1.0)
	cinta.custom_minimum_size = Vector2(0, 40)
	cinta.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tc := HudUtil.label("OBJETIVO", 15, HudUtil.COLOR_DORADO)
	tc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cinta.add_child(tc)
	cinta.visible = false   # la cinta «OBJETIVO» ocupaba 40 px: el rombo dorado ya lo indica
	vobj.add_child(cinta)
	var po := HudUtil.panel("CajaDorada")
	po.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vobj.add_child(po)
	var fo := HBoxContainer.new()
	fo.add_theme_constant_override("separation", 10)
	fo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	po.add_child(fo)
	var marca := HudUtil.icono("decoracion/x2/rombo_dorado.png")
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fo.add_child(marca)
	var lbl := HudUtil.label("", 16)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fo.add_child(lbl)
	var tachado := ColorRect.new()
	tachado.color = HudUtil.COLOR_TEAL
	tachado.anchor_left = 0.0
	tachado.anchor_right = 0.0
	tachado.anchor_top = 0.55
	tachado.anchor_bottom = 0.55
	tachado.offset_top = -1
	tachado.offset_bottom = 1
	tachado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_child(tachado)
	o.caja = caja
	o.panel = vobj
	o.lbl = lbl
	o.marca = marca
	o.linea_tachado = tachado
