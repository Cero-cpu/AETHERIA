class_name DibujoSiluetaBordes
extends RefCounted
## Geometría de una silueta: filas de aire y tramos de contorno (horizontales y verticales con huecos en puertas).
## `aire` es una máscara w*h (1 = espacio recorrible); r0 es la esquina de la sala en px de mundo.


static func _es_aire(aire: PackedByteArray, w: int, h: int, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and aire[y * w + x] == 1


static func filas(aire: PackedByteArray, w: int, h: int, r0: Vector2) -> Array[Rect2]:
	var c := DibujoSilueta.CELDA_SIL
	var res: Array[Rect2] = []
	for y in h:
		var x := 0
		while x < w:
			if aire[y * w + x] == 1:
				var x0 := x
				while x < w and aire[y * w + x] == 1:
					x += 1
				res.append(Rect2(r0 + Vector2(x0, y) * c, Vector2(x - x0, 1) * c))
			else:
				x += 1
	return res


static func lineas(aire: PackedByteArray, w: int, h: int, r0: Vector2, sid: String) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	_horizontales(res, aire, w, h, r0)
	_verticales(res, aire, w, h, r0, _huecos_puerta(sid))
	return res


## Huecos de puerta: tramos verticales del contorno junto a cada puerta de esta sala.
static func _huecos_puerta(sid: String) -> Array[Rect2]:
	var huecos: Array[Rect2] = []
	for pu in DatosMapa.cargar().get("puertas", []):
		if pu.sala == sid:
			huecos.append(Rect2(pu.pos[0] - 72.0, pu.pos[1] - 44.0, 144.0, 76.0))
	return huecos


## Bordes horizontales (entre filas y-1 / y).
static func _horizontales(res: Array[PackedVector2Array], aire: PackedByteArray, w: int, h: int, r0: Vector2) -> void:
	var c := DibujoSilueta.CELDA_SIL
	for y in h + 1:
		var x := 0
		while x < w:
			if _es_aire(aire, w, h, x, y - 1) != _es_aire(aire, w, h, x, y):
				var x0 := x
				while x < w and _es_aire(aire, w, h, x, y - 1) != _es_aire(aire, w, h, x, y):
					x += 1
				res.append(PackedVector2Array([r0 + Vector2(x0, y) * c, r0 + Vector2(x, y) * c]))
			else:
				x += 1


## Bordes verticales (entre columnas x-1 / x), cortados en las puertas.
static func _verticales(res: Array[PackedVector2Array], aire: PackedByteArray, w: int, h: int, r0: Vector2, huecos: Array[Rect2]) -> void:
	var c := DibujoSilueta.CELDA_SIL
	for x in w + 1:
		var y := 0
		while y < h:
			if _es_aire(aire, w, h, x - 1, y) != _es_aire(aire, w, h, x, y):
				var y0 := y
				while y < h and _es_aire(aire, w, h, x - 1, y) != _es_aire(aire, w, h, x, y):
					y += 1
				_tramo_vertical(res, r0 + Vector2(x, y0) * c, r0 + Vector2(x, y) * c, huecos)
			else:
				y += 1


static func _tramo_vertical(res: Array[PackedVector2Array], a: Vector2, b: Vector2, huecos: Array[Rect2]) -> void:
	for hq in huecos:
		if absf(a.x - hq.get_center().x) < hq.size.x * 0.5 and b.y > hq.position.y and a.y < hq.end.y:
			if a.y < hq.position.y:
				res.append(PackedVector2Array([a, Vector2(a.x, hq.position.y)]))
			if b.y > hq.end.y:
				res.append(PackedVector2Array([Vector2(a.x, hq.end.y), b]))
			return
	res.append(PackedVector2Array([a, b]))
