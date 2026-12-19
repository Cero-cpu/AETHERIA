class_name DibujoNombres
extends RefCounted
## Nombres de zona (grandes, sobre sus salas visitadas) y de sala (si caben) en el mapa grande.


static func dibujar(ci: CanvasItem, xf: Transform2D, ancho_vista: float) -> void:
	var visitadas: Dictionary = Mundo.visitadas
	for z in DatosMapa.zonas():
		_zona(ci, xf, z, visitadas, ancho_vista)
	for sid in DatosMapa.salas():
		if visitadas.has(sid):
			_sala(ci, xf, sid)


static func _zona(ci: CanvasItem, xf: Transform2D, z: Dictionary, visitadas: Dictionary, ancho_vista: float) -> void:
	var caja := Rect2()
	var hay := false
	for sid in z.get("salas", []):
		if visitadas.has(sid) and DatosMapa.salas().has(sid):
			var r := xf * DatosMapa.rect_mapa(sid)
			caja = r if not hay else caja.merge(r)
			hay = true
	if not hay:
		return
	var nom := String(z.nombre).to_upper()
	var tam := 30
	var sz := DibujoMapa.FUENTE.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	# centrado en la parte visible de la zona; si la zona está fuera de pantalla, no se pinta
	var vis := caja.intersection(Rect2(0, -10000, ancho_vista, 20000))
	if vis.size.x < sz.x * 0.6:
		return
	var x := clampf(vis.get_center().x - sz.x * 0.5, 12.0, ancho_vista - 12.0 - sz.x)
	var base := Vector2(roundf(x), roundf(caja.position.y - 44.0))
	var col := Color(z.get("color", "#B8A8E8")).lerp(Color.WHITE, 0.35)
	ci.draw_string_outline(DibujoMapa.FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, DibujoMapa.C_CONTORNO)
	ci.draw_string(DibujoMapa.FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)


static func _sala(ci: CanvasItem, xf: Transform2D, sid: String) -> void:
	var r := xf * DatosMapa.rect_mapa(sid)
	var nom: String = DatosMapa.salas()[sid].get("nombre", sid)
	var tam := 15
	var sz := DibujoMapa.FUENTE.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	if sz.x + 16.0 > r.size.x:
		return
	var base := Vector2(roundf(r.get_center().x - sz.x * 0.5), roundf(r.position.y - 8.0))
	ci.draw_string_outline(DibujoMapa.FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, DibujoMapa.C_CONTORNO)
	ci.draw_string(DibujoMapa.FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, DibujoMapa.C_TEXTO)
