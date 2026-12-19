class_name PantallaConstruccion
extends PantallaModulo
## Árbol de nodos de la pantalla de mapa: lienzo, marco de plata, cabecera y botón Cerrar.

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")


func construir() -> void:
	p.lienzo = Control.new()
	p.lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.lienzo.clip_contents = true
	p.lienzo.draw.connect(p.dib.dibujar_lienzo)
	p.add_child(p.lienzo)
	p.zona = Control.new()
	p.zona.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(p.zona)
	ZonaSegura.vincular(p.zona)
	_marco()
	_cabecera()
	_cerrar()
	PantallaConstruccionPie.new(p).construir()


## Marco de plata con gemas (PixelLab) alrededor de toda la pantalla del mapa.
func _marco() -> void:
	var marco := NinePatchRect.new()
	marco.texture = load(PantallaConfig.M_UI + "marco_mapa.png")
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		marco.set_patch_margin(lado, 16)
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.offset_left = 6
	marco.offset_top = 6
	marco.offset_right = -6
	marco.offset_bottom = -6
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.zona.add_child(marco)


## Cabecera: zona grande + sala (arriba a la izquierda).
func _cabecera() -> void:
	var cab := VBoxContainer.new()
	cab.position = Vector2(28, 18)
	cab.add_theme_constant_override("separation", 0)
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.zona.add_child(cab)
	p.lbl_zona = PantallaWidgets.etiqueta("", 30, PantallaConfig.COLOR_DORADO, 6)
	cab.add_child(p.lbl_zona)
	p.lbl_sala = PantallaWidgets.etiqueta("", 17, PantallaConfig.COLOR_TEXTO, 4)
	cab.add_child(p.lbl_sala)


func _cerrar() -> void:
	var b := PantallaWidgets.boton("Cerrar", Vector2(104, 52), 20)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -118
	b.offset_right = -14
	b.offset_top = 14
	b.offset_bottom = 66
	b.pressed.connect(p.cerrar)
	p.zona.add_child(b)
