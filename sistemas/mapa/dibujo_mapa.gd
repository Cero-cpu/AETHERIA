class_name DibujoMapa
extends RefCounted
## Dibujo compartido por el minimapa y la pantalla de mapa. Solo lectura de Mundo y DatosMapa.
## Todo se dibuja con sprites (paneles de 9 trozos y PNG de assets/ui/mapa); no hay formas dibujadas por código.
## opciones: {"ui_x": 1|2 (escala del arte), "fuente": Font, "pulso": 0..1, "etiquetas": bool, "tam_fuente": int,
##            "cp_sel": String, "ancho_vista": float}

const FUENTE: Font = preload("res://assets/fuentes/PixelifySans.ttf")
const M := "res://assets/ui/mapa/"
const P := "res://assets/ui/paneles/"

const TEX_CRISTAL_ON: Texture2D = preload("res://capitulos/cap1/arte/texturas/checkpoint_cristal_activo.png")
const TEX_CRISTAL_OFF: Texture2D = preload("res://capitulos/cap1/arte/texturas/checkpoint_cristal_apagado.png")
const TEX_REMACHE: Texture2D = preload("res://assets/ui/decoracion/remache_violeta.png")
const TEX_REMACHE_ORO: Texture2D = preload("res://assets/ui/decoracion/remache_dorado.png")
const TEX_LINEA: Texture2D = preload("res://assets/ui/decoracion/linea_horizontal.png")
const TEX_SELECTOR: Texture2D = preload("res://assets/ui/mapa/selector.png")

const C_TEXTO := Color(0.95, 0.93, 1.0)
const C_CONTORNO := Color(0.03, 0.02, 0.09, 1.0)
const C_LINEA := Color(0.55, 0.45, 0.9, 0.8)

static var _estilos: Dictionary = {}
static var _texturas: Dictionary = {}

## Tamaño mínimo (px de pantalla) con que se dibuja una sala, para que el panel de 9 trozos tenga interior.
static func _min_sala(ux: int) -> Vector2:
	return Vector2(56, 64) if ux >= 2 else Vector2(14, 24)

static func tex(nombre: String, ux: int) -> Texture2D:
	var clave := nombre + str(ux)
	if not _texturas.has(clave):
		var ruta := M + nombre + (".png" if ux >= 2 else "_mini.png")
		if nombre == "puerta" or nombre == "jugador" or nombre.begins_with("icono_"):
			_texturas[clave] = load(ruta)
		else:
			_texturas[clave] = load(M + nombre + ".png")
	return _texturas[clave]

## Panel de 9 trozos con los márgenes del arte (x1: 6/6/6/8, x2: el doble).
static func estilo(nombre: String, ux: int) -> StyleBoxTexture:
	var clave := nombre + str(ux)
	if not _estilos.has(clave):
		var sb := StyleBoxTexture.new()
		var carpeta := P if ux < 2 else P + "x2/"
		sb.texture = load(carpeta + nombre + ".png")
		var m := 6.0 * float(ux)
		sb.texture_margin_left = m
		sb.texture_margin_right = m
		sb.texture_margin_top = m
		sb.texture_margin_bottom = m + (2.0 * float(ux) if nombre != "panel_hundido" and nombre != "panel_interior" else 0.0)
		if nombre == "panel_interior":
			sb.texture_margin_left = 3.0 * float(ux)
			sb.texture_margin_right = 3.0 * float(ux)
			sb.texture_margin_top = 3.0 * float(ux)
			sb.texture_margin_bottom = 3.0 * float(ux)
		_estilos[clave] = sb
	return _estilos[clave]

static func panel(ci: CanvasItem, nombre: String, rect: Rect2, ux: int, color := Color.WHITE) -> void:
	var sb := estilo(nombre, ux)
	sb.modulate_color = color
	sb.draw(ci.get_canvas_item(), rect)

static func dibujar(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	var datos := DatosMapa.cargar()
	if datos.is_empty():
		return
	var ux: int = opciones.get("ui_x", 1)
	var salas: Dictionary = datos.get("salas", {})
	var visitadas: Dictionary = Mundo.visitadas
	var actual: String = Mundo.sala_actual
	var fuente: Font = opciones.get("fuente", FUENTE)
	var tam_f: int = opciones.get("tam_fuente", 16)
	var pulso: float = opciones.get("pulso", 0.0)
	var vecinas := _vecinas(datos, visitadas)
	var rects := {}
	for id in salas:
		rects[id] = _rect_sala(xf, id, ux)
	# 1) salas visitadas (panel tintado por zona) y vecinas sin explorar
	for id in salas:
		var r: Rect2 = rects[id]
		if visitadas.has(id):
			if id == actual:
				panel(ci, "panel_dorado", r, ux, Color(1, 1, 1, 0.8 + 0.2 * pulso))
			else:
				panel(ci, "panel_dialogo", r, ux, _tinte_zona(id))
			if ux >= 2:   # remaches en las esquinas
				var rem: Texture2D = TEX_REMACHE_ORO if id == actual else TEX_REMACHE
				for esq in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
					ci.draw_texture(rem, (esq - rem.get_size() * 0.5).round())
		elif vecinas.has(id):
			panel(ci, "panel_hundido", r, ux, Color(1, 1, 1, 0.5))
			var q := tex("icono_inexplorado", ux)
			ci.draw_texture(q, (r.get_center() - q.get_size() * 0.5).round())
	# 2) puertas (solo de salas visitadas)
	var t_puerta := tex("puerta", ux)
	for p in datos.get("puertas", []):
		if not visitadas.has(p.sala):
			continue
		var pos: Array = p.pos
		var c := xf * DatosMapa.a_mapa(p.sala, Vector2(pos[0], pos[1]))
		ci.draw_texture(t_puerta, (c - t_puerta.get_size() * 0.5).round())
	# 3) marcas: tienda y jefe
	for m in DatosMapa.marcas():
		if not visitadas.has(m.sala):
			continue
		var mp: Array = m.pos
		var cm := xf * DatosMapa.a_mapa(m.sala, Vector2(mp[0], mp[1]))
		var t_marca: Texture2D = null
		var tono := Color.WHITE
		if m.tipo == "tienda":
			t_marca = tex("icono_tienda", ux)
		elif m.tipo == "jefe":
			t_marca = tex("icono_jefe", ux)
			if EstadoJuego.flags.get(m.get("flag", ""), false):
				tono = Color(0.55, 0.55, 0.6, 1.0)   # jefe derrotado
		if t_marca != null:
			ci.draw_texture(t_marca, (cm - t_marca.get_size() * 0.5).round(), tono)
	# 4) checkpoints: cristales del juego (dorado = activo, violeta = apagado)
	for cp in datos.get("checkpoints", []):
		if not visitadas.has(cp.sala):
			continue
		var pp: Array = cp.pos
		var c2 := xf * DatosMapa.a_mapa(cp.sala, Vector2(pp[0], pp[1]))
		var t_cp: Texture2D = TEX_CRISTAL_ON if Mundo.checkpoints_activados.has(cp.id) else TEX_CRISTAL_OFF
		var tam := t_cp.get_size() * float(ux)
		if opciones.get("cp_sel", "") == cp.id:
			var ts := TEX_SELECTOR.get_size() * float(ux)
			ci.draw_texture_rect(TEX_SELECTOR, Rect2((c2 - ts * 0.5).round(), ts), false)
		ci.draw_texture_rect(t_cp, Rect2((c2 - tam * 0.5).round(), tam), false)
	# 5) nombres (solo pantalla de mapa)
	if opciones.get("etiquetas", false):
		_etiquetas(ci, rects, salas, visitadas, fuente, tam_f, opciones.get("ancho_vista", 0.0))
	# 6) jugador: retrato de Vespera en su marco
	var j := Mundo.get_tree().get_first_node_in_group("player") as Node2D
	if j != null and actual != "" and DatosMapa.salas().has(actual):
		var pj := xf * DatosMapa.a_mapa(actual, j.global_position)
		var t_j := tex("jugador", ux)
		ci.draw_texture(t_j, (pj - t_j.get_size() * 0.5 - Vector2(0, roundf(pulso * 2.0))).round())

## Rect de la sala en pantalla, ampliado hasta el tamaño mínimo del panel.
static func _rect_sala(xf: Transform2D, id: String, ux: int) -> Rect2:
	var r := xf * DatosMapa.rect_mapa(id)
	var mn := _min_sala(ux)
	if r.size.x < mn.x:
		r = r.grow_individual((mn.x - r.size.x) * 0.5, 0, (mn.x - r.size.x) * 0.5, 0)
	if r.size.y < mn.y:
		r = r.grow_individual(0, (mn.y - r.size.y) * 0.5, 0, (mn.y - r.size.y) * 0.5)
	return r

static func _etiquetas(ci: CanvasItem, rects: Dictionary, salas: Dictionary, visitadas: Dictionary, fuente: Font, tam_f: int, ancho_vista: float) -> void:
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
		var fila := 0
		var caja := Rect2()
		while fila < 6:
			var ty := r.position.y - 12.0 - float(fila) * alto
			caja = Rect2(tx - 4.0, ty - float(tam_f), sz.x + 8.0, alto)
			var choca := false
			for o in ocupados:
				if o.intersects(caja):
					choca = true
					break
			if not choca:
				break
			fila += 1
		ocupados.append(caja)
		if fila > 0:   # línea guía (sprite) hasta la sala
			var gx := clampf(r.get_center().x, caja.position.x + 4.0, caja.end.x - 4.0)
			var largo := r.position.y - (caja.end.y - 2.0)
			ci.draw_set_transform(Vector2(gx, caja.end.y - 2.0), PI * 0.5, Vector2.ONE)
			ci.draw_texture_rect(TEX_LINEA, Rect2(0, -8, largo, 16), false, C_LINEA)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var base := Vector2(tx, caja.position.y + float(tam_f))
		ci.draw_string_outline(fuente, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, 5, C_CONTORNO)
		ci.draw_string(fuente, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, C_TEXTO)

static func _tinte_zona(sala: String) -> Color:
	var z := DatosMapa.zona_de(sala)
	return Color(z.get("tinte", "#FFFFFF")) if not z.is_empty() else Color.WHITE

## Miniatura de un elemento de la leyenda, dentro de un cuadro de 20x20 (todo con sprites).
static func icono_leyenda(ci: CanvasItem, tipo: String) -> void:
	var c := Vector2(10, 10)
	match tipo:
		"actual":
			ci.draw_texture_rect(load(P + "panel_dorado.png"), Rect2(2, 2, 16, 16), false)
		"puerta":
			var t := tex("puerta", 2)
			ci.draw_texture(t, c - t.get_size() * 0.5)
		"guardado":
			ci.draw_texture(TEX_CRISTAL_ON, c - TEX_CRISTAL_ON.get_size() * 0.5)
		"tienda":
			ci.draw_texture(tex("icono_tienda", 1), c - Vector2(8, 8))
		"jefe":
			ci.draw_texture(tex("icono_jefe", 1), c - Vector2(8, 8))
		"inexplorado":
			ci.draw_texture(tex("icono_inexplorado", 1), c - Vector2(8, 8))
		"jugador":
			ci.draw_texture(tex("jugador", 1), c - Vector2(8, 8))

## Salas no visitadas conectadas por puerta a una visitada.
static func _vecinas(datos: Dictionary, visitadas: Dictionary) -> Dictionary:
	var v := {}
	for p in datos.get("puertas", []):
		if visitadas.has(p.sala) and not visitadas.has(p.hacia):
			v[p.hacia] = true
	return v
