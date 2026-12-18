class_name VesperaFuegoProyectil
extends RefCounted
## Dibuja los cuadros de la bola de fuego en vuelo: cabeza irregular + lenguas que ondulan + chispas.

const CUADROS := 8
const W := 120
const H := 66
## Centro de la cabeza de la bola dentro del lienzo (px del lienzo).
const CX := 96.0
const CY := 33.0

## Lenguas de la cola: largo (px del lienzo), altura relativa al radio y ancho relativo.
const LENGUAS_LARGO: Array[float] = [92.0, 74.0, 66.0, 50.0, 38.0]
const LENGUAS_Y: Array[float] = [0.0, -0.55, 0.5, -0.95, 0.9]
const LENGUAS_ANCHO: Array[float] = [0.8, 0.5, 0.5, 0.36, 0.3]


static func dibujar(f: int) -> Image:
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var fase := TAU * float(f) / float(CUADROS)
	var radio := 14.0 + 1.6 * sin(fase) + 0.8 * sin(fase * 2.0 + 1.0)
	var largo := 92.0
	var calor := PackedFloat32Array()
	calor.resize(W * H)
	calor.fill(-1.0)
	for y in H:
		for x in W:
			var dx := float(x) - CX
			var dy := float(y) - CY
			var h := _calor_pixel(dx, dy, radio, largo, fase)
			if h >= 0.0:
				calor[y * W + x] = h
	for y in H:
		for x in W:
			var h := calor[y * W + x]
			if h < 0.0:
				continue
			var t := clampf((CX - float(x)) / largo, 0.0, 1.0)
			# la punta de la cola se deshace en chispas que cambian cada cuadro
			if t > 0.45 and VesperaFuegoPaleta.hash_ruido(x, y, f) < (t - 0.45) * 0.9:
				continue
			var borde := _es_borde(calor, x, y)
			if borde and t < 0.6:
				im.set_pixel(x, y, VesperaFuegoPaleta.C_BORDE)
			else:
				im.set_pixel(x, y, VesperaFuegoPaleta.color_calor(h, x, y))
	_chispas(im, f, calor)
	return im


## Calor (0..1) del píxel o -1 si queda fuera de la llama.
## Cabeza irregular (el radio varía con el ángulo) + 5 lenguas que se afilan y ondulan hacia atrás.
static func _calor_pixel(dx: float, dy: float, radio: float, _largo: float, fase: float) -> float:
	var mejor := -1.0
	var d := sqrt(dx * dx + dy * dy)
	var ang := atan2(dy, dx)
	var r_ang := radio * (1.0 + 0.10 * sin(ang * 3.0 + fase) + 0.07 * sin(ang * 5.0 - fase * 2.0))
	if d <= r_ang:
		mejor = 1.0 - d / r_ang * 0.8
	if dx < 7.0:
		for i in LENGUAS_LARGO.size():
			var largo: float = LENGUAS_LARGO[i]
			var t := clampf(-dx / largo, 0.0, 1.0)
			if t >= 1.0:
				continue
			var ond := sin(fase * (1.0 + float(i % 2)) + dx * (0.10 + 0.03 * float(i)) + float(i) * 1.7) * (3.0 + 1.4 * float(i)) * t
			var cy := LENGUAS_Y[i] * radio * (1.0 - t * 0.55) + ond - 6.0 * t * t
			var w: float = radio * LENGUAS_ANCHO[i] * pow(1.0 - t, 0.9) * (0.85 + 0.15 * sin(fase * 3.0 + dx * 0.3 + float(i)))
			var q := absf(dy - cy)
			if q <= w:
				var c := (1.0 - q / maxf(w, 0.001)) * pow(1.0 - t, 0.55) * (0.95 - 0.1 * float(i))
				mejor = maxf(mejor, c)
	return mejor


static func _es_borde(calor: PackedFloat32Array, x: int, y: int) -> bool:
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + o.x
		var ny: int = y + o.y
		if nx < 0 or ny < 0 or nx >= W or ny >= H:
			return true
		if calor[ny * W + nx] < 0.0:
			return true
	return false


## Chispas sueltas por detrás de la bola; avanzan hacia atrás cuadro a cuadro.
static func _chispas(im: Image, f: int, calor: PackedFloat32Array) -> void:
	for j in 4:
		var avance := float((f * 11 + j * 23) % 64)
		var x := int(CX - 34.0 - avance)
		var y := int(CY + sin(float(j) * 2.3 + float(f) * 0.9) * (10.0 + avance * 0.12))
		if x < 1 or y < 1 or x >= W - 2 or y >= H - 2:
			continue
		if calor[y * W + x] >= 0.0:
			continue
		var c := VesperaFuegoPaleta.C_ROSA if (j + f) % 2 == 0 else VesperaFuegoPaleta.C_CLARO
		for oy in 2:
			for ox in 2:
				im.set_pixel(x + ox, y + oy, c)
