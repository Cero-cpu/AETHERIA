class_name OrnamentoMenu
extends Control
## Ornamentos del menú dibujados en píxel (PixelDibujo): filigranas con espirales, rombos y puntos.
## tipo: "base" (divisor con lunas bajo el emblema), "corona" (sobre títulos de página), "sello" (sigilo tras el emblema),
## "marcador" (destello junto a la opción elegida), "marco" (caja de la opción elegida; ocupa todo su tamaño).
## espejo: para "marcador", dibuja la versión que mira a la izquierda.

const PX := 3.0
const ROJO := Color("#E0203A")
const ROJO_OSC := Color("#5E0812")

var tipo := "base"
var espejo := false
var color := Color("#F4EEEE")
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
		"marco":
			custom_minimum_size = Vector2(10, 10)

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

## Estrella de 4 puntas (destello): rv vertical, rh horizontal, rc en diagonal.
func _estrella(c: Vector2, rv: float, rc: float, col: Color, rh := -1.0) -> void:
	var h := rv if rh < 0.0 else rh
	PixelDibujo.poligono(self, PackedVector2Array([c + Vector2(0, -rv), c + Vector2(rc, -rc), c + Vector2(h, 0), c + Vector2(rc, rc),
		c + Vector2(0, rv), c + Vector2(-rc, rc), c + Vector2(-h, 0), c + Vector2(-rc, -rc)]), col, PX)

## Luna creciente abierta hacia `lado` (+1 derecha, -1 izquierda).
func _luna(c: Vector2, r: float, lado: float, col: Color) -> void:
	var a := 0.0 if lado > 0.0 else PI
	PixelDibujo.arco(self, c, r, a + PI * 0.35, a + PI * 1.65, col, 2, PX)

func _draw() -> void:
	var c := (size * 0.5).floor()
	var brillo := 0.8 + 0.2 * sin(_t * 1.6)
	var col := Color(color, color.a * brillo)
	var tenue := Color(color, 0.45 * brillo)
	match tipo:
		"base":
			# divisor: línea blanca con lunas en las puntas y destello central (menú carmesí)
			var L := size.x * 0.5 - 18.0
			var rojo := Color(ROJO, brillo)
			for lado in [-1.0, 1.0]:
				PixelDibujo.linea(self, c + Vector2(lado * 30, 0), c + Vector2(lado * (L - 12), 0), col, 1, PX)
				_luna(c + Vector2(lado * (L - 2), 0), 12.0, -lado, col)
				# línea roja fina debajo con anillos pequeños
				PixelDibujo.linea(self, c + Vector2(lado * 40, PX * 3), c + Vector2(lado * (L - 40), PX * 3), Color(ROJO, 0.55 * brillo), 1, PX)
				PixelDibujo.anillo(self, c + Vector2(lado * (L - 46), PX * 4), 7.0, Color(ROJO, 0.6 * brillo), 1, PX)
				PixelDibujo.anillo(self, c + Vector2(lado * L * 0.45, PX * 4), 5.0, Color(ROJO, 0.45 * brillo), 1, PX)
				# flechas que apuntan al centro
				var f := c + Vector2(lado * 30, 0)
				PixelDibujo.linea(self, f, f + Vector2(lado * 9, -7), col, 1, PX)
				PixelDibujo.linea(self, f, f + Vector2(lado * 9, 7), col, 1, PX)
				_rombo(c + Vector2(lado * 46, 0), 4.0, rojo)
			_estrella(c, 22.0, 6.0, col, 20.0)
			_estrella(c, 10.0, 3.0, ROJO_OSC)
			_rombo(c, 3.0, rojo)
		"sello":
			# sigilo carmesí tras el emblema: anillos, rayos largos tipo brújula y destellos que giran despacio
			var r := 132.0
			var pulso := 0.75 + 0.25 * sin(_t * 1.2)
			var vivo := Color("#FF4A5C")
			var fuerte := Color(vivo, 0.95 * pulso)
			var medio := Color(vivo, 0.6 * pulso)
			var suave := Color(vivo, 0.35 * pulso)
			PixelDibujo.disco(self, c, r + 4.0, Color(0.12, 0.0, 0.02, 0.45))
			PixelDibujo.disco(self, c, r * 0.62, Color(ROJO_OSC, 0.5))
			PixelDibujo.anillo(self, c, r, fuerte, 2, PX)
			PixelDibujo.anillo(self, c, r - 14.0, medio, 1, PX)
			PixelDibujo.anillo(self, c, r * 0.62, suave, 1, PX)
			PixelDibujo.anillo(self, c, r + 16.0, suave, 1, PX)
			# rayos: largos a los lados, cortos arriba y abajo
			for lado in [-1.0, 1.0]:
				_estrella(c + Vector2(lado * (r + 50.0), 0), 8.0, 4.0, fuerte, 58.0)
				_estrella(c + Vector2(0, lado * (r + 26.0)), 34.0, 4.0, fuerte, 8.0)
			for i in 8:   # destellos pequeños sobre el anillo, giran
				var a := _t * 0.12 + (i + 0.5) * TAU / 8.0
				_estrella(c + Vector2.from_angle(a) * (r - 7.0), 7.0, 2.0, medio)
			for i in 24:
				var a := -_t * 0.06 + i * TAU / 24.0
				var lg := 9.0 if i % 3 == 0 else 4.0
				PixelDibujo.linea(self, c + Vector2.from_angle(a) * (r + 16.0), c + Vector2.from_angle(a) * (r + 16.0 + lg), suave, 1, PX)
		"corona":
			# punta central hacia arriba con dos volutas a los lados
			PixelDibujo.poligono(self, PackedVector2Array([c + Vector2(0, -22), c + Vector2(6, 6), c + Vector2(-6, 6)]), col, PX)
			draw_rect(Rect2(_p(c + Vector2(0, -28)), Vector2(PX, PX)), Color(1, 1, 1, brillo))
			for lado in [-1.0, 1.0]:
				_espiral(c + Vector2(lado * 26, 0), 12.0, lado, col)
				PixelDibujo.linea(self, c + Vector2(lado * 8, 12), c + Vector2(lado * 64, 12), tenue, 1, PX)
				_rombo(c + Vector2(lado * 72, 12), 4.0, tenue)
		"marcador":
			# destello rojo con chevrones que apuntan al texto; late suavemente hacia dentro
			var s := -1.0 if espejo else 1.0
			var dx := s * roundf(sin(_t * 4.0) * 1.5) * PX
			var punta := c + Vector2(s * 12 + dx, 0)
			_estrella(punta - Vector2(s * 16, 0), 13.0, 4.0, Color(ROJO, brillo), 15.0)
			_rombo(punta - Vector2(s * 16, 0), 3.0, ROJO_OSC)
			for k in 2:
				var q := punta + Vector2(s * k * 9.0, 0)
				PixelDibujo.linea(self, q, q + Vector2(-s * 6, -6), Color(ROJO, brillo), 1, PX)
				PixelDibujo.linea(self, q, q + Vector2(-s * 6, 6), Color(ROJO, brillo), 1, PX)
		"marco":
			# caja de la opción elegida: hexágono alargado con fondo granate y doble borde rojo
			var w := size.x * 0.5
			var h := size.y * 0.5
			var pts := PackedVector2Array([c + Vector2(-w + h, -h), c + Vector2(w - h, -h), c + Vector2(w, 0),
				c + Vector2(w - h, h), c + Vector2(-w + h, h), c + Vector2(-w, 0)])
			PixelDibujo.poligono(self, pts, Color(0.09, 0.0, 0.02, 0.88), PX)
			pts.append(pts[0])
			PixelDibujo.polilinea(self, pts, Color(ROJO, brillo), 1, PX)
			var dentro := PackedVector2Array()
			for q in pts:
				dentro.append(c + (q - c) * Vector2((w - 8.0) / w, (h - 7.0) / h))
			PixelDibujo.polilinea(self, dentro, Color(ROJO, 0.35 * brillo), 1, PX)
