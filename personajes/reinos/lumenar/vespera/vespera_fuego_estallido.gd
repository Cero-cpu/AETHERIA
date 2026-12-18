class_name VesperaFuegoEstallido
extends RefCounted
## Dibuja los cuadros del estallido: impacto (96x96) y destello en la mano (72x48).

const CUADROS_IMPACTO := 8
const CUADROS_DESTELLO := 5
const IMP := 96
const DES_W := 72
const DES_H := 48


## Estallido de fuego: un núcleo que se encoge y siete lóbulos que salen despedidos y se apagan. u: 0..1.
static func dibujar(lado: int, u: float, fuerza: float) -> Image:
	var im := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var c := float(lado) * 0.5
	var r_nucleo := 20.0 * fuerza * (1.0 - u * 0.85)
	var lobulos := PackedFloat32Array()
	for k in 7:
		var a := TAU * float(k) / 7.0 + 0.55 * sin(float(k) * 2.9)
		var alcance := (6.0 + 30.0 * pow(u, 0.7)) * fuerza * (0.7 + 0.45 * absf(sin(float(k) * 1.7 + 0.6)))
		var rad := (11.0 * pow(1.0 - u, 0.8) + 2.5) * fuerza * (0.75 + 0.4 * absf(sin(float(k) * 2.3)))
		lobulos.append(c + cos(a) * alcance)
		lobulos.append(c + sin(a) * alcance - 5.0 * u * fuerza)   # el fuego sube un poco
		lobulos.append(rad)
	for y in lado:
		for x in lado:
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var h := -1.0
			var d := sqrt((px - c) * (px - c) + (py - c) * (py - c))
			if d <= r_nucleo:
				h = 1.0 - d / maxf(r_nucleo, 0.001) * 0.55
			for k in 7:
				var lx := lobulos[k * 3]
				var ly := lobulos[k * 3 + 1]
				var lr := lobulos[k * 3 + 2]
				var dl := sqrt((px - lx) * (px - lx) + (py - ly) * (py - ly))
				if dl <= lr:
					h = maxf(h, (1.0 - dl / lr) * 0.85 + 0.12)
			if h < 0.0:
				continue
			im.set_pixel(x, y, VesperaFuegoPaleta.color_calor(h * (1.0 - u * 0.5), x, y))
	_borde_en_imagen(im)
	# se deshace al apagarse: se borra después del contorno para no dejar cruces oscuras
	for y in lado:
		for x in lado:
			if im.get_pixel(x, y).a > 0.0 and VesperaFuegoPaleta.hash_ruido(x, y, int(u * 100.0)) < u * u * 0.8:
				im.set_pixel(x, y, Color(0, 0, 0, 0))
	return im


static func dibujar_destello(u: float) -> Image:
	var base := dibujar(DES_H, u, 0.55)   # cuadrado pequeño: se coloca centrado en la mano
	var im := Image.create(DES_W, DES_H, false, Image.FORMAT_RGBA8)
	im.blit_rect(base, Rect2i(0, 0, DES_H, DES_H), Vector2i((DES_W - DES_H) / 2, 0))
	return im


## Contorno oscuro 1 px en los píxeles opacos que tocan el vacío (solo cuando están poco calientes).
static func _borde_en_imagen(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var marcar: Array[Vector2i] = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if im.get_pixel(x, y).a < 0.5:
				continue
			if im.get_pixel(x + 1, y).a < 0.5 or im.get_pixel(x - 1, y).a < 0.5 \
					or im.get_pixel(x, y + 1).a < 0.5 or im.get_pixel(x, y - 1).a < 0.5:
				marcar.append(Vector2i(x, y))
	for p in marcar:
		im.set_pixelv(p, VesperaFuegoPaleta.C_BORDE)
