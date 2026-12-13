class_name PixelDibujo
## Dibujo en bloques de píxel para efectos hechos por código (_draw).
## Sustituye draw_line / draw_arc / draw_circle por versiones "pixel art": todo cae en una
## rejilla de `px` unidades de mundo y sin bordes suaves.

const PX := 2.0

static func _bloque(ci: CanvasItem, p: Vector2, col: Color, px: float, vistos: Dictionary = {}) -> void:
	var celda := (p / px).floor()
	if vistos.has(celda):
		return
	vistos[celda] = true
	ci.draw_rect(Rect2(celda * px, Vector2(px, px)), col)

static func linea(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, grosor := 1, px := PX) -> void:
	var largo := a.distance_to(b)
	var n := maxi(int(largo / px), 1)
	var vistos := {}
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for g in grosor:
			_bloque(ci, p + Vector2(0, g * px), col, px, vistos)

static func polilinea(ci: CanvasItem, pts: PackedVector2Array, col: Color, grosor := 1, px := PX) -> void:
	for i in pts.size() - 1:
		linea(ci, pts[i], pts[i + 1], col, grosor, px)

static func arco(ci: CanvasItem, centro: Vector2, r: float, a0: float, a1: float, col: Color, grosor := 1, px := PX) -> void:
	var paso := px / maxf(r, px)
	var a := a0
	var vistos := {}
	while a <= a1:
		var p := centro + Vector2.from_angle(a) * r
		for g in grosor:
			_bloque(ci, p + Vector2.from_angle(a) * (g * px), col, px, vistos)
		a += paso

static func anillo(ci: CanvasItem, centro: Vector2, r: float, col: Color, grosor := 1, px := PX) -> void:
	arco(ci, centro, r, 0.0, TAU, col, grosor, px)

static func disco(ci: CanvasItem, centro: Vector2, r: float, col: Color, px := PX) -> void:
	var y := -r
	while y <= r:
		var ancho := sqrt(maxf(r * r - y * y, 0.0))
		var x0 := floorf((centro.x - ancho) / px) * px
		var x1 := ceilf((centro.x + ancho) / px) * px
		ci.draw_rect(Rect2(x0, floorf((centro.y + y) / px) * px, x1 - x0, px), col)
		y += px

## Relleno de un polígono en bloques de píxel (comprueba el centro de cada celda).
static func poligono(ci: CanvasItem, pts: PackedVector2Array, col: Color, px := PX) -> void:
	if pts.size() < 3:
		return
	var mn := pts[0]
	var mx := pts[0]
	for p in pts:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	var y := floorf(mn.y / px) * px
	while y <= mx.y:
		var x := floorf(mn.x / px) * px
		while x <= mx.x:
			if Geometry2D.is_point_in_polygon(Vector2(x, y) + Vector2(px, px) * 0.5, pts):
				ci.draw_rect(Rect2(x, y, px, px), col)
			x += px
		y += px
