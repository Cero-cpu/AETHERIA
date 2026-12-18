class_name HudJefeMarco
extends RefCounted
## Construcción del marco de la barra de la jefa (parte estática de HudJefe).


## Marco de la barra: relleno violeta, eco de daño, marcas de los tres corazones y marco 9-slice.
static func crear(vj: Control, al_redimensionar: Callable) -> Dictionary:
	var marco := Control.new()
	marco.custom_minimum_size = Vector2(HudUtil.ANCHO_JEFE, 62)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vj.add_child(marco)
	var eco := TextureProgressBar.new()
	var fill := TextureProgressBar.new()
	for par in [[eco, "barra_jefe_eco.png"], [fill, "barra_jefe_relleno.png"]]:
		var b: TextureProgressBar = par[0]
		b.texture_progress = load(HudUtil.UI_JEFE + par[1])
		b.nine_patch_stretch = true
		b.step = 0.01
		b.max_value = 1.0
		b.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.offset_left = 80
		b.offset_right = -80
		b.offset_top = 18
		b.offset_bottom = -20
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marco.add_child(b)
	for k in [1, 2]:   # marcas de los tres corazones
		var m := ColorRect.new()
		m.color = Color("#0B0818")
		m.anchor_left = 0.0
		m.anchor_right = 0.0
		m.offset_top = 18
		m.offset_bottom = 42
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.set_meta("k", k)
		marco.add_child(m)
	var n := NinePatchRect.new()
	n.texture = load(HudUtil.UI_JEFE + "barra_jefe_marco.png")
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.patch_margin_left = 84
	n.patch_margin_right = 86
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(n)
	marco.resized.connect(al_redimensionar)
	var txt := Label.new()   # HudJefe.set_barra espera un texto; la barra de la jefa no muestra números
	txt.visible = false
	marco.add_child(txt)
	return {"marco": marco, "fill": fill, "eco": eco, "texto": txt, "tween": null}
