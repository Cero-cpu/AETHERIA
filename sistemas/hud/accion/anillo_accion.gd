class_name AnilloAccion
extends Control
## Cara circular de un boton de accion (hijo del boton tactil): sprites de disco e icono, barrido de enfriamiento
## y anillo de recarga radiales (TextureProgressBar) y tecla en PC.

var accion := ""
var _frac := -1.0
var _barrido: TextureProgressBar
var _anillo: TextureProgressBar

func _init(a: String, icono: String, tecla: String) -> void:
	accion = a
	name = "Anillo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(HudArte.sprite("disco_boton"))
	var ic := HudArte.sprite("icono_" + icono)
	ic.offset_left = 14
	ic.offset_top = 14
	ic.offset_right = -14
	ic.offset_bottom = -14
	add_child(ic)
	_barrido = HudArte.radial("fondo_circular", Color(1, 1, 1, 0.72))
	add_child(_barrido)
	_anillo = HudArte.radial("anillo_carga")
	add_child(_anillo)
	resized.connect(func() -> void:
		HudArte.ajustar_radial(_barrido, size)
		HudArte.ajustar_radial(_anillo, size))
	if tecla != "":
		var k := HudArte.sprite("tecla_fondo", false)
		k.anchor_left = 0.78   # sobre el borde del circulo, no en la esquina del cuadrado
		k.anchor_right = 0.78
		k.anchor_top = 0.78
		k.anchor_bottom = 0.78
		k.offset_left = -11
		k.offset_top = -11
		k.offset_right = 11
		k.offset_bottom = 11
		add_child(k)
		var l := Label.new()
		l.text = tecla
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", HudArte.DORADO)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.add_child(l)

func _process(_delta: float) -> void:
	var f := ConsultaAccion.fraccion(self, accion)
	if is_equal_approx(f, _frac):
		return
	_frac = f
	_barrido.value = f
	_anillo.value = 1.0 - f
	_anillo.visible = f > 0.001
