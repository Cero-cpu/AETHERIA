class_name DibujoEtiquetas
extends RefCounted
## Nombres de las salas visitadas sobre el mapa, apilados en filas para que no se solapen.


static func dibujar(
		ci: CanvasItem, rects: Dictionary, salas: Dictionary, visitadas: Dictionary, fuente: Font, tam_f: int, ancho_vista: float
) -> void:
	var ids: Array = []
	for id in salas:
		if visitadas.has(id):
			ids.append(id)
	ids.sort_custom(func(a, b): return (rects[a] as Rect2).position.x < (rects[b] as Rect2).position.x)
	var ocupados: Array[Rect2] = []
	var alto := float(tam_f) + 6.0
	for id in ids:
		var r: Rect2 = rects[id]
		var nom: String = salas[id].get("nombre", id)
		var sz := fuente.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f)
		var tx := r.get_center().x - sz.x * 0.5
		if ancho_vista > 0.0:
			tx = clampf(tx, 4.0, maxf(4.0, ancho_vista - sz.x - 4.0))
		var fila := _fila_libre(r, sz, tx, tam_f, alto, ocupados)
		var caja := Rect2(tx - 4.0, r.position.y - 12.0 - float(mini(fila, 5)) * alto - float(tam_f), sz.x + 8.0, alto)
		ocupados.append(caja)
		if fila > 0:   # línea guía (sprite) hasta la sala
			_guia(ci, r, caja)
		var base := Vector2(tx, caja.position.y + float(tam_f))
		ci.draw_string_outline(fuente, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, 5, DibujoMapa.C_CONTORNO)
		ci.draw_string(fuente, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, DibujoMapa.C_TEXTO)


## Primera fila (0 = pegada a la sala, hasta 5) cuya caja no choca con otros nombres ya puestos.
static func _fila_libre(r: Rect2, sz: Vector2, tx: float, tam_f: int, alto: float, ocupados: Array[Rect2]) -> int:
	var fila := 0
	while fila < 6:
		var ty := r.position.y - 12.0 - float(fila) * alto
		var caja := Rect2(tx - 4.0, ty - float(tam_f), sz.x + 8.0, alto)
		var choca := false
		for o in ocupados:
			if o.intersects(caja):
				choca = true
				break
		if not choca:
			break
		fila += 1
	return fila


static func _guia(ci: CanvasItem, r: Rect2, caja: Rect2) -> void:
	var gx := clampf(r.get_center().x, caja.position.x + 4.0, caja.end.x - 4.0)
	var largo := r.position.y - (caja.end.y - 2.0)
	ci.draw_set_transform(Vector2(gx, caja.end.y - 2.0), PI * 0.5, Vector2.ONE)
	ci.draw_texture_rect(DibujoMapa.TEX_LINEA, Rect2(0, -8, largo, 16), false, DibujoMapa.C_LINEA)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
