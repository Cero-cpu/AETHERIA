class_name DibujoSalas
extends RefCounted
## Mapa pequeño (minimapa y variante x2 por paneles): salas, puertas, marcadores, nombres y jugador.


static func dibujar(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	var datos := DatosMapa.cargar()
	if datos.is_empty():
		return
	var ux: int = opciones.get("ui_x", 1)
	var salas: Dictionary = datos.get("salas", {})
	var visitadas: Dictionary = Mundo.visitadas
	var actual: String = Mundo.sala_actual
	var vecinas := DibujoMarcadores.vecinas(datos, visitadas)
	var rects := {}
	for id in salas:
		rects[id] = rect_sala(xf, id, ux)
	_salas(ci, rects, vecinas, actual, ux, opciones.get("pulso", 0.0))
	_puertas(ci, xf, datos, visitadas, ux)
	DibujoMarcadores.marcadores(ci, xf, datos, visitadas, ux, opciones)
	if opciones.get("etiquetas", false):   # nombres (solo pantalla de mapa)
		var fuente: Font = opciones.get("fuente", DibujoMapa.FUENTE)
		DibujoEtiquetas.dibujar(ci, rects, salas, visitadas, fuente, opciones.get("tam_fuente", 16), opciones.get("ancho_vista", 0.0))
	DibujoMarcadores.jugador(ci, xf, actual, ux, opciones.get("pulso", 0.0))


## Salas visitadas (panel tintado por zona) y vecinas sin explorar.
static func _salas(ci: CanvasItem, rects: Dictionary, vecinas: Dictionary, actual: String, ux: int, pulso: float) -> void:
	for id in rects:
		var r: Rect2 = rects[id]
		if Mundo.visitadas.has(id):
			if id == actual:
				DibujoRecursos.panel(ci, "panel_dorado", r, ux, Color(1, 1, 1, 0.8 + 0.2 * pulso))
			else:
				DibujoRecursos.panel(ci, "panel_dialogo", r, ux, _tinte_zona(id))
			if ux >= 2:   # remaches en las esquinas
				var rem: Texture2D = DibujoMapa.TEX_REMACHE_ORO if id == actual else DibujoMapa.TEX_REMACHE
				for esq in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
					ci.draw_texture(rem, (esq - rem.get_size() * 0.5).round())
		elif vecinas.has(id):
			DibujoRecursos.panel(ci, "panel_hundido", r, ux, Color(1, 1, 1, 0.5))
			var q := DibujoRecursos.tex("icono_inexplorado", ux)
			ci.draw_texture(q, (r.get_center() - q.get_size() * 0.5).round())


## Puertas (solo de salas visitadas).
static func _puertas(ci: CanvasItem, xf: Transform2D, datos: Dictionary, visitadas: Dictionary, ux: int) -> void:
	var t_puerta := DibujoRecursos.tex("puerta", ux)
	for pu in datos.get("puertas", []):
		if not visitadas.has(pu.sala):
			continue
		var pos: Array = pu.pos
		var c := xf * DatosMapa.a_mapa(pu.sala, Vector2(pos[0], pos[1]))
		ci.draw_texture(t_puerta, (c - t_puerta.get_size() * 0.5).round())


## Rect de la sala en pantalla, ampliado hasta el tamaño mínimo del panel.
static func rect_sala(xf: Transform2D, id: String, ux: int) -> Rect2:
	var r := xf * DatosMapa.rect_mapa(id)
	var mn := _min_sala(ux)
	if r.size.x < mn.x:
		r = r.grow_individual((mn.x - r.size.x) * 0.5, 0, (mn.x - r.size.x) * 0.5, 0)
	if r.size.y < mn.y:
		r = r.grow_individual(0, (mn.y - r.size.y) * 0.5, 0, (mn.y - r.size.y) * 0.5)
	return r


## Tamaño mínimo (px de pantalla) con que se dibuja una sala, para que el panel de 9 trozos tenga interior.
static func _min_sala(ux: int) -> Vector2:
	return Vector2(56, 64) if ux >= 2 else Vector2(14, 24)


static func _tinte_zona(sala: String) -> Color:
	var z := DatosMapa.zona_de(sala)
	return Color(z.get("tinte", "#FFFFFF")) if not z.is_empty() else Color.WHITE
