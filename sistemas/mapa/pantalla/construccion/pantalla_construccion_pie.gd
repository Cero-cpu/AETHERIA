class_name PantallaConstruccionPie
extends PantallaModulo
## Controles de cámara (+ − ◎), leyenda, progreso y selección de punto de guardado (pie de la pantalla).


func construir() -> void:
	_botones_camara()
	p.zona.add_child(PantallaLeyenda.crear())
	_progreso()
	_seleccion()


## Útiles sobre todo en táctil: + − ◎ a la derecha.
func _botones_camara() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.offset_left = -70
	col.offset_right = -14
	col.offset_top = -92
	col.offset_bottom = 92
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.zona.add_child(col)
	for d in [["+", func(): p.cam.zoom_por(1.35)], ["−", func(): p.cam.zoom_por(1.0 / 1.35)], ["◎", p.cam.centrar_en_jugador]]:
		var b := PantallaWidgets.boton(d[0], Vector2(56, 56), 26)
		b.pressed.connect(d[1])
		col.add_child(b)


func _progreso() -> void:
	var l := PantallaWidgets.etiqueta("", 14, PantallaConfig.COLOR_SUAVE, 4)
	l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.offset_right = -24
	l.offset_bottom = -14
	p.zona.add_child(l)
	p.lbl_progreso = l


func _seleccion() -> void:
	p.lbl_sel = PantallaWidgets.etiqueta("", 20, PantallaConfig.COLOR_DORADO, 5)
	p.lbl_sel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.lbl_sel.offset_top = -150
	p.lbl_sel.offset_bottom = -118
	p.lbl_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.zona.add_child(p.lbl_sel)
	var b := PantallaWidgets.boton("Viajar aquí", Vector2(200, 56), 22)
	b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	b.offset_left = -100
	b.offset_right = 100
	b.offset_top = -114
	b.offset_bottom = -58
	b.visible = false
	b.pressed.connect(p.seleccion.viajar)
	p.zona.add_child(b)
	p.btn_viajar = b
