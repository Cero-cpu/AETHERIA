class_name PantallaWidgets
extends RefCounted
## Fábrica de etiquetas y botones con el estilo de la pantalla de mapa.


static func etiqueta(texto: String, tam: int, color: Color, contorno := 0) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if contorno > 0:
		l.add_theme_color_override("font_outline_color", DibujoMapa.C_CONTORNO)
		l.add_theme_constant_override("outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func boton(texto: String, tam: Vector2, fuente: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = tam
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fuente)
	for est in [["normal", "normal"], ["hover", "hover"], ["pressed", "pulsado"], ["focus", "hover"]]:
		var sb := StyleBoxTexture.new()
		sb.texture = load(PantallaConfig.M_UI + "boton_%s.png" % est[1])
		sb.set_texture_margin_all(16)
		sb.set_content_margin_all(10)
		b.add_theme_stylebox_override(est[0], sb)
	b.add_theme_color_override("font_color", Color("#E6F2FF"))
	b.add_theme_color_override("font_hover_color", Color("#9CF0E4"))
	b.add_theme_color_override("font_pressed_color", Color("#4DE0CC"))
	return b
