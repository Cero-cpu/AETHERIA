class_name DibujoTrazo
extends RefCounted
## Trazos de tinta a mano y salas como cámara de mapa (relleno + contorno con sombra).


## Temblor de trazo a mano: desplazamiento estable (depende del punto del mapa, no del tiempo).
static func _temblor(p_mapa: Vector2, amp: float) -> Vector2:
	var hx := sin(p_mapa.x * 12.9898 + p_mapa.y * 78.233) * 43758.5453
	var hy := sin(p_mapa.x * 39.3468 + p_mapa.y * 11.135) * 24634.6345
	return Vector2(hx - floorf(hx) - 0.5, hy - floorf(hy) - 0.5) * 2.0 * amp


## Línea de tinta a mano entre dos puntos de mapa: se trocea cada ~14 px de pantalla con un leve temblor.
static func trazo(ci: CanvasItem, xf: Transform2D, a: Vector2, b: Vector2, col: Color, grosor: float) -> void:
	var pa := xf * a
	var pb := xf * b
	var n := maxi(1, int(pa.distance_to(pb) / 14.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var m := a.lerp(b, float(i) / n)
		var q := xf * m
		if i > 0 and i < n:
			q += _temblor(m, grosor * 0.35)
		pts.append(q)
	ci.draw_polyline(pts, col, grosor, true)
	ci.draw_circle(pa, grosor * 0.5, col)
	ci.draw_circle(pb, grosor * 0.5, col)


## Sala como cámara de mapa: interior relleno + contorno de tinta grueso (con sombra) + huecos en puertas.
static func sala_silueta(ci: CanvasItem, xf: Transform2D, sid: String, tinta: Color, relleno: Color, grosor := 3.0) -> void:
	var s := DibujoSilueta.obtener(sid)
	var off := DatosMapa.offset_de(sid)
	if s.is_empty():
		var r := xf * DatosMapa.rect_mapa(sid)
		ci.draw_rect(r, relleno)
		ci.draw_rect(r, tinta, false, grosor)
		return
	var k := xf.get_scale().x
	for f: Rect2 in s.aire:
		var q := Rect2(xf * (f.position + off), f.size * k)
		ci.draw_rect(q.grow_individual(0, 0.5, 0, 0.5), relleno)
	# sombra del trazo (da grosor de tinta) y trazo principal
	var sombra := Color(0.0, 0.0, 0.0, 0.45)
	for l: PackedVector2Array in s.lineas:
		var a := l[0] + off
		var b := l[1] + off
		ci.draw_line(xf * a + Vector2(0, grosor * 0.6), xf * b + Vector2(0, grosor * 0.6), sombra, grosor + 1.0)
	for l: PackedVector2Array in s.lineas:
		trazo(ci, xf, l[0] + off, l[1] + off, tinta, grosor)
