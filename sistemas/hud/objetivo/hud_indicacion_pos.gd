class_name HudIndicacionPos
extends RefCounted
## Posiciones del panel de indicación según el contexto (jefa, móvil u PC).


## Encima de la barra de la jefa, sin taparla.
static func sobre_jefa(panel: Control, panel_jefe: Control) -> void:
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var alto_jefe := panel_jefe.get_combined_minimum_size().y
	panel.offset_bottom = -(HudUtil.MARGEN_JEFE + alto_jefe + 10.0)
	panel.offset_top = panel.offset_bottom - 44.0


## Arriba, bajo el objetivo: los botones táctiles ocupan la parte inferior.
static func bajo_objetivo(panel: Control, caja: Control) -> void:
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.grow_vertical = Control.GROW_DIRECTION_END
	var y := 12.0 + caja.get_combined_minimum_size().y + 8.0
	panel.offset_top = y
	panel.offset_bottom = y + 40.0


## Cerca del borde inferior (PC sin botones táctiles).
static func abajo(panel: Control) -> void:
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -16.0
	panel.offset_top = -56.0
