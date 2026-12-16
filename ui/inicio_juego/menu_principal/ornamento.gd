class_name OrnamentoMenu
extends Control
## Ornamentos del menú dibujados en píxel (PixelDibujo): filigranas con espirales, rombos y puntos.
## tipo: "base" (bajo el título, ancho), "corona" (sobre el título), "marcador" (junto a la opción elegida).
## espejo: para "marcador", dibuja la versión que mira a la izquierda.

const PX := 3.0

var tipo := "base"
var espejo := false
var color := Color("#CFE8FF")
var _t := 0.0

func _init(p_tipo := "base", p_espejo := false) -> void:
	tipo = p_tipo
	espejo = p_espejo
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	match tipo:
		"base":
			custom_minimum_size = Vector2(600, 54)
		"corona":
			custom_minimum_size = Vector2(200, 48)
		"sello":
			custom_minimum_size = Vector2(10, 10)
		"marcador":
			custom_minimum_size = Vector2(54, 30)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _p(v: Vector2) -> Vector2:
	return (v / PX).floor() * PX

func _rombo(c: Vector2, r: float, col: Color) -> void:
	PixelDibujo.poligono(self, PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col, PX)

## Espiral pequeña: arco que se cierra hacia dentro, acabado en un punto.
func _espiral(c: Vector2, r: float, sentido: float, col: Color) -> void:
	var a0 := -PI * 0.5
	var pasos := 22
	var prev := c + Vector2.from_angle(a0) * r
	for i in range(1, pasos + 1):
		var t := float(i) / pasos
		var ang := a0 + sentido * t * TAU * 0.85
		var rr := r * (1.0 - t * 0.55)
		var q := c + Vector2.from_angle(ang) * rr
		PixelDibujo.linea(self, prev, q, col, 1, PX)
		prev = q
	draw_rect(Rect2(_p(prev), Vector2(PX, PX)), col)

func _draw() -> void:
	var c := (size * 0.5).floor()
	var brillo := 0.8 + 0.2 * sin(_t * 1.6)
	var col := Color(color, color.a * brillo)
	var tenue := Color(color, 0.45 * brillo)
	match tipo:
		"base":
			var L := size.x * 0.5 - 22.0
			for lado in [-1.0, 1.0]:
				# línea principal que se afina, con espiral al final
				PixelDibujo.linea(self, c + Vector2(lado * 20, 0), c + Vector2(lado * (L - 14), 0), col, 1, PX)
				PixelDibujo.linea(self, c + Vector2(lado * 34, PX * 2), c + Vector2(lado * L * 0.62, PX * 2), tenue, 1, PX)
				_espiral(c + Vector2(lado * (L - 2), -10), 15.0, -lado, col)
				_espiral(c + Vector2(lado * (L - 30), 9), 7.0, lado, tenue)
				# espinas
				for k in 3:
					var x: float = lado * (48.0 + k * L * 0.22)
					PixelDibujo.linea(self, c + Vector2(x, 0), c + Vector2(x + lado * 6, -6), tenue, 1, PX)
				draw_rect(Rect2(_p(c + Vector2(lado * 13, 0)), Vector2(PX, PX)), col)
			_rombo(c, 12.0, col)
			_rombo(c, 6.0, Color(0.04, 0.08, 0.16, 1))
			_rombo(c, 3.0, Color(1, 1, 1, brillo))
			_rombo(c + Vector2(-26, 0), 4.0, tenue)
			_rombo(c + Vector2(26, 0), 4.0, tenue)
		"sello":
			# círculo mágico muy tenue que gira detrás del título
			var r := 150.0
			var tc := Color(color, 0.10 + 0.04 * sin(_t * 0.8))
			PixelDibujo.anillo(self, c, r, tc, 1, PX)
			PixelDibujo.anillo(self, c, r - 14.0, tc, 1, PX)
			PixelDibujo.anillo(self, c, r * 0.55, Color(tc, tc.a * 0.8), 1, PX)
			for i in 24:
				var a := _t * 0.08 + i * TAU / 24.0
				var largo := 8.0 if i % 3 == 0 else 4.0
				PixelDibujo.linea(self, c + Vector2.from_angle(a) * (r - 14.0), c + Vector2.from_angle(a) * (r - 14.0 + largo), tc, 1, PX)
			for i in 6:   # hexagrama que gira al revés
				var a1 := -_t * 0.12 + i * TAU / 6.0
				var a2 := a1 + TAU / 3.0
				PixelDibujo.linea(self, c + Vector2.from_angle(a1) * (r * 0.55), c + Vector2.from_angle(a2) * (r * 0.55), Color(tc, tc.a * 0.8), 1, PX)
		"corona":
			# punta central hacia arriba con dos volutas a los lados
			PixelDibujo.poligono(self, PackedVector2Array([c + Vector2(0, -22), c + Vector2(6, 6), c + Vector2(-6, 6)]), col, PX)
			draw_rect(Rect2(_p(c + Vector2(0, -28)), Vector2(PX, PX)), Color(1, 1, 1, brillo))
			for lado in [-1.0, 1.0]:
				_espiral(c + Vector2(lado * 26, 0), 12.0, lado, col)
				PixelDibujo.linea(self, c + Vector2(lado * 8, 12), c + Vector2(lado * 64, 12), tenue, 1, PX)
				_rombo(c + Vector2(lado * 72, 12), 4.0, tenue)
		"marcador":
			# voluta + rombo que apunta al texto; late suavemente hacia dentro
			var s := -1.0 if espejo else 1.0
			var dx := s * roundf(sin(_t * 4.0) * 1.5) * PX
			var punta := c + Vector2(s * 16 + dx, 0)
			_rombo(punta, 6.0, col)
			_rombo(punta, 2.0, Color(1, 1, 1, brillo))
			PixelDibujo.linea(self, punta - Vector2(s * 8, 0), punta - Vector2(s * 26, 0), col, 1, PX)
			_espiral(punta - Vector2(s * 30, -5), 6.0, s, tenue)
