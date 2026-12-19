class_name DibujoPasillos
extends RefCounted
## Pasillos entre puertas enlazadas del mapa grande (solo si se conoce al menos un lado).


static func dibujar(ci: CanvasItem, xf: Transform2D, datos: Dictionary, visitadas: Dictionary, grosor: float) -> void:
	var hechas := {}
	for pu in datos.get("puertas", []):
		if not visitadas.has(pu.sala):
			continue
		var a := xf * DatosMapa.a_mapa(pu.sala, Vector2(pu.pos[0], pu.pos[1]))
		var vuelta = null
		for q in datos.get("puertas", []):
			if q.sala == pu.hacia and q.hacia == pu.sala:
				vuelta = q
		if vuelta != null:
			var clave := [pu.sala, pu.hacia]
			clave.sort()
			if hechas.has(str(clave)):
				continue
			hechas[str(clave)] = true
			_enlace(ci, xf, pu, vuelta, a, visitadas.has(pu.hacia), grosor)
		if not visitadas.has(pu.hacia):
			var t_p := DibujoRecursos.tex("puerta", 2)
			ci.draw_texture(t_p, (a - t_p.get_size() * 0.5).round())


## Pasillo relleno entre dos salas visitadas, o línea discontinua si el otro lado es desconocido.
static func _enlace(ci: CanvasItem, xf: Transform2D, pu: Dictionary, vuelta: Dictionary, a: Vector2, conocido: bool, grosor: float) -> void:
	var tinta: Color = DibujoGrande.colores_zona(pu.sala).tinta
	if not conocido:
		var b := xf * DatosMapa.a_mapa(vuelta.sala, Vector2(vuelta.pos[0], vuelta.pos[1]))
		ci.draw_dashed_line(a, b, Color(tinta, 0.5), grosor, 5.0)
		return
	# tramo relleno con paredes de tinta arriba y abajo, que une las dos aberturas
	var ma := DatosMapa.a_mapa(pu.sala, Vector2(pu.pos[0], pu.pos[1]))
	var mb := DatosMapa.a_mapa(vuelta.sala, Vector2(vuelta.pos[0], vuelta.pos[1]))
	var x0 := minf(ma.x, mb.x) - 8.0
	var x1 := maxf(ma.x, mb.x) + 8.0
	var techo := maxf(ma.y, mb.y) - 44.0
	var suelo := maxf(ma.y, mb.y) + 32.0
	var rel: Color = DibujoGrande.colores_zona(pu.sala).relleno
	ci.draw_rect(Rect2(xf * Vector2(x0, techo), Vector2(x1 - x0, suelo - techo) * xf.get_scale().x), rel)
	DibujoTrazo.trazo(ci, xf, Vector2(x0, techo), Vector2(x1, techo), tinta, grosor)
	DibujoTrazo.trazo(ci, xf, Vector2(x0, suelo), Vector2(x1, suelo), tinta, grosor)
