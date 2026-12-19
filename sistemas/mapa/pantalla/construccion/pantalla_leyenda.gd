class_name PantallaLeyenda
extends RefCounted
## Leyenda de iconos del pie izquierdo de la pantalla de mapa.


static func crear() -> Control:
	var flujo := HFlowContainer.new()
	flujo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	flujo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	flujo.offset_left = 24
	flujo.offset_right = 760
	flujo.offset_top = -40
	flujo.offset_bottom = -12
	flujo.add_theme_constant_override("h_separation", 16)
	flujo.add_theme_constant_override("v_separation", 2)
	flujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var items := [["jugador", "Tú"], ["guardado", "Guardado (toca para viajar)"], ["tienda", "Tienda"], ["jefe", "Jefe"]]
	items.append(["inexplorado", "Sin explorar"])
	for e in items:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := Control.new()
		chip.custom_minimum_size = Vector2(20, 20)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tipo: String = e[0]
		chip.draw.connect(func(): DibujoMapa.icono_leyenda(chip, tipo))
		h.add_child(chip)
		h.add_child(PantallaWidgets.etiqueta(e[1], 14, PantallaConfig.COLOR_SUAVE, 4))
		flujo.add_child(h)
	return flujo
