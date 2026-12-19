class_name DibujoGrande
extends RefCounted
## Mapa grande: salas por silueta, pasillos entre puertas, inexploradas punteadas y marcadores.


static func dibujar(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	var datos := DatosMapa.cargar()
	if datos.is_empty():
		return
	var visitadas: Dictionary = Mundo.visitadas
	var actual: String = Mundo.sala_actual
	var pulso: float = opciones.get("pulso", 0.0)
	var grosor := clampf(xf.get_scale().x * 9.0, 2.0, 4.0)
	_inexploradas(ci, xf, datos, visitadas)
	_visitadas(ci, xf, visitadas, actual, pulso, grosor)
	DibujoPasillos.dibujar(ci, xf, datos, visitadas, grosor)
	# tienda, jefe, guardados y jugador
	DibujoMarcadores.marcadores(ci, xf, datos, visitadas, 2, opciones)
	DibujoMarcadores.jugador(ci, xf, actual, 2, pulso)


## Vecinas sin explorar: contorno punteado.
static func _inexploradas(ci: CanvasItem, xf: Transform2D, datos: Dictionary, visitadas: Dictionary) -> void:
	for id in DibujoMarcadores.vecinas(datos, visitadas):
		if not DatosMapa.salas().has(id):
			continue
		var r := xf * DatosMapa.rect_mapa(id)
		var c := Color(0.718, 0.824, 0.929, 0.35)
		var ne := Vector2(r.end.x, r.position.y)
		var so := Vector2(r.position.x, r.end.y)
		for lado in [[r.position, ne], [ne, r.end], [r.end, so], [so, r.position]]:
			ci.draw_dashed_line(lado[0], lado[1], c, 1.5, 6.0)
		var q := DibujoRecursos.tex("icono_inexplorado", 2)
		ci.draw_texture(q, (r.get_center() - q.get_size() * 0.5).round(), Color(1, 1, 1, 0.6))


static func _visitadas(ci: CanvasItem, xf: Transform2D, visitadas: Dictionary, actual: String, pulso: float, grosor: float) -> void:
	for id in DatosMapa.salas():
		if not visitadas.has(id):
			continue
		var col := colores_zona(id)
		var tinta: Color = col.tinta
		if id == actual:
			tinta = Color(1.0, 0.86, 0.5).lerp(Color.WHITE, 0.25 * pulso)
		DibujoTrazo.sala_silueta(ci, xf, id, tinta, col.relleno, grosor)


## Colores de una zona para el mapa: tinta (contorno), relleno (interior) y base.
static func colores_zona(sid: String) -> Dictionary:
	var z := DatosMapa.zona_de(sid)
	var base := Color(z.get("color", "#B8A8E8")) if not z.is_empty() else Color("#ADC8E3")
	return {"tinta": base.lerp(Color(0.96, 0.94, 0.88), 0.6), "relleno": Color(base.darkened(0.55), 0.92), "base": base}
