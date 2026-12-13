class_name DibujoMapa
extends RefCounted
## Dibujo compartido por el minimapa y la pantalla de mapa. Solo lectura de Mundo y DatosMapa.
## opciones: {"fuente": Font, "pulso": float (0..1), "etiquetas": bool, "tam_fuente": int}

const C_RELLENO := Color(0.13, 0.11, 0.30, 0.92)
const C_BORDE := Color(0.55, 0.38, 0.95, 1.0)
const C_ACTUAL := Color(0.96, 0.8, 0.38, 1.0)
const C_DESCONOCIDA := Color(0.55, 0.5, 0.75, 0.45)
const C_PUERTA := Color(0.3, 0.88, 0.8, 1.0)
const C_CP_ON := Color(0.96, 0.8, 0.38, 1.0)
const C_CP_OFF := Color(0.5, 0.5, 0.55, 1.0)

static func dibujar(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	var datos := DatosMapa.cargar()
	if datos.is_empty():
		return
	var salas: Dictionary = datos.get("salas", {})
	var visitadas: Dictionary = Mundo.visitadas
	var actual: String = Mundo.sala_actual
	var escala := xf.get_scale().x
	var fuente: Font = opciones.get("fuente", null)
	var tam_f: int = opciones.get("tam_fuente", 16)
	var vecinas := _vecinas(datos, visitadas)
	# 1) salas visitadas y vecinas
	for id in salas:
		var r := xf * DatosMapa.rect_mapa(id)
		if visitadas.has(id):
			ci.draw_rect(r, C_RELLENO, true)
			ci.draw_rect(r, C_ACTUAL if id == actual else C_BORDE, false, 3.0 if id == actual else 2.0)
		elif vecinas.has(id):
			_punteado(ci, r, C_DESCONOCIDA)
			if fuente != null:
				var t := "?"
				var ts := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f)
				ci.draw_string(fuente, r.get_center() + Vector2(-ts.x * 0.5, ts.y * 0.3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, C_DESCONOCIDA)
	# 2) puertas (solo de salas visitadas)
	for p in datos.get("puertas", []):
		if not visitadas.has(p.sala):
			continue
		var pos: Array = p.pos
		var c := xf * DatosMapa.a_mapa(p.sala, Vector2(pos[0], pos[1]))
		var h := maxf(4.0, 80.0 * escala)
		ci.draw_rect(Rect2(c - Vector2(3, h * 0.5), Vector2(6, h)), C_PUERTA, true)
	# 3) checkpoints
	for cp in datos.get("checkpoints", []):
		if not visitadas.has(cp.sala):
			continue
		var pp: Array = cp.pos
		var c2 := xf * DatosMapa.a_mapa(cp.sala, Vector2(pp[0], pp[1]))
		var col := C_CP_ON if Mundo.checkpoints_activados.has(cp.id) else C_CP_OFF
		var s: float = opciones.get("cp_tam", 6.0)
		if opciones.get("cp_sel", "") == cp.id:
			ci.draw_arc(c2, s * 1.9, 0.0, TAU, 24, Color.WHITE, 2.0)
		ci.draw_colored_polygon(PackedVector2Array([c2 + Vector2(0, -s), c2 + Vector2(s, 0), c2 + Vector2(0, s), c2 + Vector2(-s, 0)]), col)
	# 4) nombres (solo pantalla de mapa)
	if opciones.get("etiquetas", false) and fuente != null:
		var n_et := 0
		for id in salas:
			if visitadas.has(id):
				n_et += 1
				var r2 := xf * DatosMapa.rect_mapa(id)
				var nom: String = salas[id].get("nombre", id)
				var sz := fuente.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f)
				var tx := r2.get_center().x - sz.x * 0.5
				if opciones.has("ancho_vista"):
					tx = clampf(tx, 4.0, maxf(4.0, float(opciones.ancho_vista) - sz.x - 4.0))
				ci.draw_string(fuente, Vector2(tx, r2.position.y - 8 - (26.0 if n_et % 2 == 0 else 0.0)), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, Color(0.95, 0.93, 1.0))
	# 5) jugador
	var j := Mundo.get_tree().get_first_node_in_group("player") as Node2D
	if j != null and actual != "" and DatosMapa.salas().has(actual):
		var pj := xf * DatosMapa.a_mapa(actual, j.global_position)
		var pulso: float = opciones.get("pulso", 0.0)
		ci.draw_circle(pj, 5.0 + 3.0 * pulso, Color(1, 1, 1, 0.35 * (1.0 - pulso)))
		ci.draw_circle(pj, 3.5, Color.WHITE)

## Salas no visitadas conectadas por puerta a una visitada.
static func _vecinas(datos: Dictionary, visitadas: Dictionary) -> Dictionary:
	var v := {}
	for p in datos.get("puertas", []):
		if visitadas.has(p.sala) and not visitadas.has(p.hacia):
			v[p.hacia] = true
	return v

static func _punteado(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var a := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		ci.draw_dashed_line(a[i], a[(i + 1) % 4], col, 2.0, 8.0)
