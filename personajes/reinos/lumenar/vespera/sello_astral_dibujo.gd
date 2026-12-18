class_name SelloAstralDibujo
extends RefCounted
## Dibujo del Sello Astral: círculo mágico de frente a la cámara, estrella girando y runas.


## Llamar desde el _draw() del sello. `r` ya incluye la escala de aparición.
static func dibujar(s: SelloAstral, r: float, a: float, t: float) -> void:
	var lav := SelloAstral.COL_LAVANDA
	var osc := SelloAstral.COL_OSCURO
	var vio := SelloAstral.COL_VIOLETA
	s.draw_set_transform(s._centro(), 0.0, Vector2.ONE)
	PixelDibujo.disco(s, Vector2.ZERO, r, Color(osc, 0.35 * a))
	PixelDibujo.anillo(s, Vector2.ZERO, r, Color(vio, a))
	PixelDibujo.anillo(s, Vector2.ZERO, r * 0.72, Color(lav, a * 0.9))
	PixelDibujo.anillo(s, Vector2.ZERO, r * 0.3, Color(vio, a))
	# Estrella de 6 puntas girando + runas en el anillo
	var giro := t * 0.8
	for k in 2:
		var pts := PackedVector2Array()
		for i in 3:
			var ang := giro + k * PI / 3.0 + i * TAU / 3.0
			pts.append((Vector2.from_angle(ang) * r * 0.72))
		pts.append(pts[0])
		PixelDibujo.polilinea(s, pts, Color(lav, a))
	for i in 8:
		var ang := -giro * 0.6 + i * TAU / 8.0
		var c := (Vector2.from_angle(ang) * r * 0.86)
		s.draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), Color(lav, a))
		s.draw_rect(Rect2(c - Vector2(0.5, 0.5), Vector2(1, 1)), Color(osc, a))
	s.draw_set_transform(Vector2.ZERO)
