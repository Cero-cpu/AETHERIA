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

const C_TEXTO := Color(0.933, 0.965, 0.996)
const C_CONTORNO := Color(0.024, 0.055, 0.086, 1.0)
const C_LINEA := Color(0.486, 0.678, 0.867, 0.8)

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
	_marcadores(ci, xf, datos, visitadas, ux, opciones)
	# 5) nombres (solo pantalla de mapa)
	if opciones.get("etiquetas", false):
		_etiquetas(ci, rects, salas, visitadas, fuente, tam_f, opciones.get("ancho_vista", 0.0))
	_jugador(ci, xf, actual, ux, pulso)

## Tienda, jefe y checkpoints (compartido por minimapa y pantalla de mapa).
static func _marcadores(ci: CanvasItem, xf: Transform2D, datos: Dictionary, visitadas: Dictionary, ux: int, opciones: Dictionary) -> void:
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

## 6) jugador: retrato de Vespera en su marco
static func _jugador(ci: CanvasItem, xf: Transform2D, actual: String, ux: int, pulso: float) -> void:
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

# ─────────────────────────── Pantalla de mapa grande: siluetas reales ───────────────────────────

const SILUETAS := "res://capitulos/cap1/mapa/siluetas/"
const CELDA_SIL := 8.0
static var _siluetas: Dictionary = {}

## Silueta de una sala (generar_siluetas_mapa.gd) convertida en cámara cerrada, en px de mundo locales:
## {"aire": Array[Rect2] (filas de espacio recorrible), "lineas": Array[PackedVector2Array] (contorno: techo,
## paredes, suelo y plataformas, con huecos en las puertas)}. {} si no hay silueta.
static func silueta(sid: String) -> Dictionary:
	if _siluetas.has(sid):
		return _siluetas[sid]
	var res := {}
	var ruta := SILUETAS + sid + ".png"
	if ResourceLoader.exists(ruta):
		var img := (load(ruta) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var w := img.get_width()
		var h := img.get_height()
		var aire := PackedByteArray()
		aire.resize(w * h)
		for y in h:
			for x in w:
				var al := img.get_pixel(x, y).a
				aire[y * w + x] = 1 if al > 0.05 and al < 0.6 else 0
		var es_aire := func(x: int, y: int) -> bool:
			return x >= 0 and y >= 0 and x < w and y < h and aire[y * w + x] == 1
		var r0 := DatosMapa.rect_de(sid).position
		var C := CELDA_SIL
		var filas: Array[Rect2] = []
		for y in h:
			var x := 0
			while x < w:
				if aire[y * w + x] == 1:
					var x0 := x
					while x < w and aire[y * w + x] == 1:
						x += 1
					filas.append(Rect2(r0 + Vector2(x0, y) * C, Vector2(x - x0, 1) * C))
				else:
					x += 1
		# huecos de puerta: tramos verticales del contorno junto a cada puerta de esta sala
		var huecos: Array[Rect2] = []
		for p in DatosMapa.cargar().get("puertas", []):
			if p.sala == sid:
				huecos.append(Rect2(p.pos[0] - 72.0, p.pos[1] - 44.0, 144.0, 76.0))
		var lineas: Array[PackedVector2Array] = []
		# bordes horizontales (entre filas y-1 / y)
		for y in h + 1:
			var x := 0
			while x < w:
				if es_aire.call(x, y - 1) != es_aire.call(x, y):
					var x0 := x
					while x < w and es_aire.call(x, y - 1) != es_aire.call(x, y):
						x += 1
					lineas.append(PackedVector2Array([r0 + Vector2(x0, y) * C, r0 + Vector2(x, y) * C]))
				else:
					x += 1
		# bordes verticales (entre columnas x-1 / x), cortados en las puertas
		for x in w + 1:
			var y := 0
			while y < h:
				if es_aire.call(x - 1, y) != es_aire.call(x, y):
					var y0 := y
					while y < h and es_aire.call(x - 1, y) != es_aire.call(x, y):
						y += 1
					var a := r0 + Vector2(x, y0) * C
					var b := r0 + Vector2(x, y) * C
					var cortado := false
					for hq in huecos:
						if absf(a.x - hq.get_center().x) < hq.size.x * 0.5 and b.y > hq.position.y and a.y < hq.end.y:
							if a.y < hq.position.y:
								lineas.append(PackedVector2Array([a, Vector2(a.x, hq.position.y)]))
							if b.y > hq.end.y:
								lineas.append(PackedVector2Array([Vector2(a.x, hq.end.y), b]))
							cortado = true
							break
					if not cortado:
						lineas.append(PackedVector2Array([a, b]))
				else:
					y += 1
		res = {"aire": filas, "lineas": lineas}
	_siluetas[sid] = res
	return res

## Colores de una zona para el mapa: tinta (contorno), relleno (interior) y base.
static func colores_zona(sid: String) -> Dictionary:
	var z := DatosMapa.zona_de(sid)
	var base := Color(z.get("color", "#B8A8E8")) if not z.is_empty() else Color("#ADC8E3")
	return {"tinta": base.lerp(Color(0.96, 0.94, 0.88), 0.6), "relleno": Color(base.darkened(0.55), 0.92), "base": base}

## Temblor de trazo a mano: desplazamiento estable (depende del punto del mapa, no del tiempo).
static func _temblor(p_mapa: Vector2, amp: float) -> Vector2:
	var hx := sin(p_mapa.x * 12.9898 + p_mapa.y * 78.233) * 43758.5453
	var hy := sin(p_mapa.x * 39.3468 + p_mapa.y * 11.135) * 24634.6345
	return Vector2(hx - floorf(hx) - 0.5, hy - floorf(hy) - 0.5) * 2.0 * amp

## Línea de tinta a mano entre dos puntos de mapa: se trocea cada ~14 px de pantalla con un leve temblor.
static func _trazo(ci: CanvasItem, xf: Transform2D, a: Vector2, b: Vector2, col: Color, grosor: float) -> void:
	var pa := xf * a
	var pb := xf * b
	var n := maxi(1, int(pa.distance_to(pb) / 14.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var m := a.lerp(b, float(i) / n)
		var q := xf * m
		if i > 0 and i < n:
			q += _temblor(m, grosor * 0.35)
		pts.append(q)
	ci.draw_polyline(pts, col, grosor, true)
	ci.draw_circle(pa, grosor * 0.5, col)
	ci.draw_circle(pb, grosor * 0.5, col)

## Sala como cámara de mapa: interior relleno + contorno de tinta grueso (con sombra) + huecos en puertas.
static func sala_silueta(ci: CanvasItem, xf: Transform2D, sid: String, tinta: Color, relleno: Color, grosor := 3.0) -> void:
	var s := silueta(sid)
	var off := DatosMapa.offset_de(sid)
	if s.is_empty():
		var r := xf * DatosMapa.rect_mapa(sid)
		ci.draw_rect(r, relleno)
		ci.draw_rect(r, tinta, false, grosor)
		return
	var k := xf.get_scale().x
	for f: Rect2 in s.aire:
		var q := Rect2(xf * (f.position + off), f.size * k)
		ci.draw_rect(q.grow_individual(0, 0.5, 0, 0.5), relleno)
	# sombra del trazo (da grosor de tinta) y trazo principal
	var sombra := Color(0.0, 0.0, 0.0, 0.45)
	for l: PackedVector2Array in s.lineas:
		var a := l[0] + off
		var b := l[1] + off
		ci.draw_line(xf * a + Vector2(0, grosor * 0.6), xf * b + Vector2(0, grosor * 0.6), sombra, grosor + 1.0)
	for l: PackedVector2Array in s.lineas:
		_trazo(ci, xf, l[0] + off, l[1] + off, tinta, grosor)

## Mapa grande: salas por silueta, pasillos entre puertas, inexploradas punteadas y marcadores.
static func dibujar_grande(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	var datos := DatosMapa.cargar()
	if datos.is_empty():
		return
	var visitadas: Dictionary = Mundo.visitadas
	var actual: String = Mundo.sala_actual
	var pulso: float = opciones.get("pulso", 0.0)
	var k := xf.get_scale().x
	var grosor := clampf(k * 9.0, 2.0, 4.0)
	# 1) vecinas sin explorar: contorno punteado
	for id in _vecinas(datos, visitadas):
		if not DatosMapa.salas().has(id):
			continue
		var r := xf * DatosMapa.rect_mapa(id)
		var c := Color(0.718, 0.824, 0.929, 0.35)
		for lado in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
			ci.draw_dashed_line(lado[0], lado[1], c, 1.5, 6.0)
		var q := tex("icono_inexplorado", 2)
		ci.draw_texture(q, (r.get_center() - q.get_size() * 0.5).round(), Color(1, 1, 1, 0.6))
	# 2) salas visitadas
	for id in DatosMapa.salas():
		if not visitadas.has(id):
			continue
		var col := colores_zona(id)
		var tinta: Color = col.tinta
		if id == actual:
			tinta = Color(1.0, 0.86, 0.5).lerp(Color.WHITE, 0.25 * pulso)
		sala_silueta(ci, xf, id, tinta, col.relleno, grosor)
	# 3) pasillos entre puertas enlazadas (solo si se conoce al menos un lado)
	var hechas := {}
	for p in datos.get("puertas", []):
		if not visitadas.has(p.sala):
			continue
		var a := xf * DatosMapa.a_mapa(p.sala, Vector2(p.pos[0], p.pos[1]))
		var vuelta = null
		for q in datos.get("puertas", []):
			if q.sala == p.hacia and q.hacia == p.sala:
				vuelta = q
		var tinta2: Color = colores_zona(p.sala).tinta
		if vuelta != null:
			var clave := [p.sala, p.hacia]
			clave.sort()
			if hechas.has(str(clave)):
				continue
			hechas[str(clave)] = true
			var b := xf * DatosMapa.a_mapa(vuelta.sala, Vector2(vuelta.pos[0], vuelta.pos[1]))
			if visitadas.has(p.hacia):
				# pasillo: tramo relleno con paredes de tinta arriba y abajo, que une las dos aberturas
				var ma := DatosMapa.a_mapa(p.sala, Vector2(p.pos[0], p.pos[1]))
				var mb := DatosMapa.a_mapa(vuelta.sala, Vector2(vuelta.pos[0], vuelta.pos[1]))
				var x0 := minf(ma.x, mb.x) - 8.0
				var x1 := maxf(ma.x, mb.x) + 8.0
				var techo := maxf(ma.y, mb.y) - 44.0
				var suelo := maxf(ma.y, mb.y) + 32.0
				var rel: Color = colores_zona(p.sala).relleno
				ci.draw_rect(Rect2(xf * Vector2(x0, techo), Vector2(x1 - x0, suelo - techo) * k), rel)
				_trazo(ci, xf, Vector2(x0, techo), Vector2(x1, techo), tinta2, grosor)
				_trazo(ci, xf, Vector2(x0, suelo), Vector2(x1, suelo), tinta2, grosor)
			else:
				ci.draw_dashed_line(a, b, Color(tinta2, 0.5), grosor, 5.0)
		if not visitadas.has(p.hacia):
			var t_p := tex("puerta", 2)
			ci.draw_texture(t_p, (a - t_p.get_size() * 0.5).round())
	# 4) tienda, jefe, guardados y jugador
	_marcadores(ci, xf, datos, visitadas, 2, opciones)
	_jugador(ci, xf, actual, 2, pulso)

## Nombres de zona (grandes, sobre sus salas visitadas) y de sala (si caben).
static func nombres_grande(ci: CanvasItem, xf: Transform2D, ancho_vista: float) -> void:
	var visitadas: Dictionary = Mundo.visitadas
	for z in DatosMapa.zonas():
		var caja := Rect2()
		var hay := false
		for sid in z.get("salas", []):
			if visitadas.has(sid) and DatosMapa.salas().has(sid):
				var r := xf * DatosMapa.rect_mapa(sid)
				caja = r if not hay else caja.merge(r)
				hay = true
		if not hay:
			continue
		var nom := String(z.nombre).to_upper()
		var tam := 30
		var sz := FUENTE.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
		# centrado en la parte visible de la zona; si la zona está fuera de pantalla, no se pinta
		var vis := caja.intersection(Rect2(0, -10000, ancho_vista, 20000))
		if vis.size.x < sz.x * 0.6:
			continue
		var x := clampf(vis.get_center().x - sz.x * 0.5, 12.0, ancho_vista - 12.0 - sz.x)
		var base := Vector2(roundf(x), roundf(caja.position.y - 44.0))
		var col := Color(z.get("color", "#B8A8E8")).lerp(Color.WHITE, 0.35)
		ci.draw_string_outline(FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, C_CONTORNO)
		ci.draw_string(FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
	for sid in DatosMapa.salas():
		if not visitadas.has(sid):
			continue
		var r := xf * DatosMapa.rect_mapa(sid)
		var nom: String = DatosMapa.salas()[sid].get("nombre", sid)
		var tam := 15
		var sz := FUENTE.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
		if sz.x + 16.0 > r.size.x:
			continue
		var base := Vector2(roundf(r.get_center().x - sz.x * 0.5), roundf(r.position.y - 8.0))
		ci.draw_string_outline(FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, C_CONTORNO)
		ci.draw_string(FUENTE, base, nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, C_TEXTO)
