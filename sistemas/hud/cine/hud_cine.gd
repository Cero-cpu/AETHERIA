class_name HudCine
extends HudModulo
## Modo cine (franjas negras, oculta el HUD y los botones táctiles) y destello a pantalla completa.

var franja_sup: ColorRect
var franja_inf: ColorRect
var destello_rect: ColorRect


func construir() -> void:
	# Franjas de cine en su propia capa (9): por debajo de los dialogos (10), para no recortar la caja de texto
	var capa_cine := CanvasLayer.new()
	capa_cine.layer = 9
	h.add_child(capa_cine)
	franja_sup = ColorRect.new()
	franja_sup.color = Color.BLACK
	franja_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	franja_sup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_cine.add_child(franja_sup)
	franja_inf = ColorRect.new()
	franja_inf.color = Color.BLACK
	franja_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	franja_inf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	franja_inf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_cine.add_child(franja_inf)
	destello_rect = ColorRect.new()   # destello a pantalla completa
	destello_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	destello_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	destello_rect.visible = false
	h._raiz.add_child(destello_rect)


func modo_cine(activo: bool) -> void:
	h._contenido.visible = not activo
	var botones := h.tactil.nodo_botones_moviles()
	if botones and activo:
		h.tactil.liberar_acciones(botones)
	if botones:
		botones.visible = not activo
	var t := h.create_tween().set_parallel(true)
	var alto := 90.0 if activo else 0.0
	t.tween_property(franja_sup, "custom_minimum_size:y", alto, 0.4)
	t.tween_property(franja_inf, "custom_minimum_size:y", alto, 0.4)


func destello(color: Color, dur: float) -> void:
	destello_rect.color = Color(color.r, color.g, color.b, 1.0)
	destello_rect.modulate.a = 1.0
	destello_rect.visible = true
	var t := h.create_tween()
	t.tween_property(destello_rect, "modulate:a", 0.0, maxf(dur, 0.01))
	t.tween_callback(func(): destello_rect.visible = false)
