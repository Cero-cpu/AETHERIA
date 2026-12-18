class_name HudJefe
extends HudModulo
## Barra de la jefa abajo en el centro (estilo metroidvania): nombre con gemas, marco PixelLab 9-slice
## (alas y rosetones), relleno violeta con eco de daño y marcas de los tres corazones.

var panel: Control
var lbl: Label
var barra: Dictionary


func construir() -> void:
	var vj := VBoxContainer.new()
	vj.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	vj.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vj.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vj.offset_bottom = -HudUtil.MARGEN_JEFE
	vj.add_theme_constant_override("separation", -6)
	vj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vj.visible = false
	h._contenido.add_child(vj)
	panel = vj
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vj.add_child(fila)
	fila.add_child(HudUtil.icono("jefe/aviso_gema.png"))
	lbl = HudUtil.label("", 18, Color("#E6DCFF"))
	lbl.add_theme_color_override("font_outline_color", Color("#0B0818"))
	lbl.add_theme_constant_override("outline_size", 6)
	fila.add_child(lbl)
	fila.add_child(HudUtil.icono("jefe/aviso_gema.png"))
	for g in [fila.get_child(0), fila.get_child(2)]:
		(g as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra = HudJefeMarco.crear(vj, colocar_marcas)


## Marcas de los tres corazones sobre el relleno (a 1/3 y 2/3 del hueco de la barra).
func colocar_marcas() -> void:
	var marco: Control = barra["marco"]
	var ancho := marco.size.x - 160.0
	for c in marco.get_children():
		if c.has_meta("k"):
			var x := 80.0 + roundf(ancho * float(c.get_meta("k")) / 3.0)
			(c as ColorRect).offset_left = x - 1.0
			(c as ColorRect).offset_right = x + 1.0


func mostrar(nombre: String, vida: float, vida_max: float) -> void:
	lbl.text = nombre.to_upper()
	barra["eco"].value = vida
	set_barra(vida, vida_max)
	panel.visible = true
	colocar_marcas.call_deferred()
	if h.mapa.minimapa:
		h.mapa.minimapa.por_jefe = true


func ocultar() -> void:
	panel.visible = false
	if h.mapa.minimapa:
		h.mapa.minimapa.por_jefe = false


func set_barra(v: float, m: float) -> void:
	var fill: Range = barra["fill"]
	var eco: Range = barra["eco"]
	var m2 := maxf(m, 1.0)
	fill.max_value = m2
	eco.max_value = m2
	var antes := fill.value
	fill.value = v
	var tw = barra["tween"]
	if tw and tw.is_valid():
		tw.kill()
	if v >= eco.value or not h.visible:
		eco.value = v
		return
	if v < antes:
		fill.modulate = Color(2.2, 2.2, 2.2)
	var t := h.create_tween()
	barra["tween"] = t
	t.tween_property(fill, "modulate", Color.WHITE, 0.15)
	t.tween_interval(0.25)
	t.tween_property(eco, "value", v, 0.4)
