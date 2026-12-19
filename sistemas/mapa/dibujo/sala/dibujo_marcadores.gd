class_name DibujoMarcadores
extends RefCounted
## Marcadores compartidos por minimapa y pantalla de mapa: tienda, jefe, guardados y jugador.


## Tienda, jefe y checkpoints.
static func marcadores(ci: CanvasItem, xf: Transform2D, datos: Dictionary, visitadas: Dictionary, ux: int, opciones: Dictionary) -> void:
	_marcas(ci, xf, visitadas, ux)
	# checkpoints: medallón con cristal (encendido = activado, gris = sin activar)
	for cp in datos.get("checkpoints", []):
		if not visitadas.has(cp.sala):
			continue
		var pp: Array = cp.pos
		var c2 := xf * DatosMapa.a_mapa(cp.sala, Vector2(pp[0], pp[1]))
		var t_cp := DibujoRecursos.tex("icono_guardado" if Mundo.checkpoints_activados.has(cp.id) else "icono_guardado_apagado", ux)
		var tam := t_cp.get_size()
		if opciones.get("cp_sel", "") == cp.id:
			var ts := DibujoMapa.TEX_SELECTOR.get_size() * float(ux)
			ci.draw_texture_rect(DibujoMapa.TEX_SELECTOR, Rect2((c2 - ts * 0.5).round(), ts), false)
		ci.draw_texture_rect(t_cp, Rect2((c2 - tam * 0.5).round(), tam), false)


## Marcas: tienda y jefe.
static func _marcas(ci: CanvasItem, xf: Transform2D, visitadas: Dictionary, ux: int) -> void:
	for m in DatosMapa.marcas():
		if not visitadas.has(m.sala):
			continue
		var mp: Array = m.pos
		var cm := xf * DatosMapa.a_mapa(m.sala, Vector2(mp[0], mp[1]))
		var t_marca: Texture2D = null
		var tono := Color.WHITE
		if m.tipo == "tienda":
			t_marca = DibujoRecursos.tex("icono_tienda", ux)
		elif m.tipo == "jefe":
			t_marca = DibujoRecursos.tex("icono_jefe", ux)
			if EstadoJuego.flags.get(m.get("flag", ""), false):
				tono = Color(0.55, 0.55, 0.6, 1.0)   # jefe derrotado
		if t_marca != null:
			ci.draw_texture(t_marca, (cm - t_marca.get_size() * 0.5).round(), tono)


## Jugador: retrato de Vespera en su marco.
static func jugador(ci: CanvasItem, xf: Transform2D, actual: String, ux: int, pulso: float) -> void:
	var j := Mundo.get_tree().get_first_node_in_group("player") as Node2D
	if j != null and actual != "" and DatosMapa.salas().has(actual):
		var pj := xf * DatosMapa.a_mapa(actual, j.global_position)
		var t_j := DibujoRecursos.tex("jugador", ux)
		ci.draw_texture(t_j, (pj - t_j.get_size() * 0.5 - Vector2(0, roundf(pulso * 2.0))).round())


## Salas no visitadas conectadas por puerta a una visitada.
static func vecinas(datos: Dictionary, visitadas: Dictionary) -> Dictionary:
	var v := {}
	for pu in datos.get("puertas", []):
		if visitadas.has(pu.sala) and not visitadas.has(pu.hacia):
			v[pu.hacia] = true
	return v
