extends SceneTree
## Auditoría (solo lectura) de las escenas del Capítulo 1.
## Uso: godot --headless --path /home/cachy/aetheria --script res://capitulos/cap1/arte/herramientas/auditar_escenas.gd
## Salida: capitulos/cap1/arte/auditoria.json  (+ AUDITORIA_AUTO.md; el informe final AUDITORIA.md se arma a partir de él)
## No modifica ninguna escena: las instancia SIN meterlas al árbol (no corren _ready ni directores).

const ESCENAS := [
	"c1_e1_cabana", "c1_e2_sendero", "c1_e3_bosque_marchito", "c1_e4_lumenar", "c1_e5_plaza",
]
const RUTA_ESCENAS := "res://capitulos/cap1/escenas/%s.tscn"
const SALIDA_JSON := "res://capitulos/cap1/arte/auditoria.json"
const SALIDA_MD := "res://capitulos/cap1/arte/AUDITORIA_AUTO.md"

const ALTO_VESPERA := 39.0
const Z_JUGADOR := 5            # Personaje (z_index=5) en Nivel_Base
const TOL_FLOTA := 4.0          # hueco máximo base-suelo aceptable
const TOL_HUNDE := 6.0          # penetración máxima aceptable
const TOL_DUP := 3.0

# Subárboles que no son decoración
const TIPOS_SALTAR := ["CharacterBody2D", "CanvasLayer", "Camera2D", "Control", "GPUParticles2D", "CPUParticles2D", "ParallaxBackground", "AudioStreamPlayer2D", "Area2D"]
const NOMBRES_SALTAR := ["Personaje", "NPCS", "enemigos", "UI", "transaccion", "Vespera", "Director", "CapaNegro"]
const GRUPOS_SALTAR := ["player", "enemigos", "civiles", "npcs"]

# [palabras clave, motivo] -> pueden flotar / no tocan suelo por diseño
const EXENTOS := [
	[["halo", "orbe", "runa", "nube", "corriente", "particula", "luz_", "luces", "brillo", "aura", "niebla", "glow", "destello", "rayo", "mota", "chispa", "humo", "vapor", "espora", "luciernaga", "polvo"], "efecto/flotante por diseño (halo, runa, nube, partícula...)"],
	[["colgante", "enredadera", "raiztecho", "techo", "viga", "lampara", "cadena", "guirnalda", "liana"], "colgante de techo/viga"],
	[["ventana", "cuadro", "cartel_pared", "toldo", "letrero", "banderin", "bandera"], "montado en pared"],
	[["cielo", "luna", "estrella", "parallax", "fondo", "montana", "lejos"], "fondo"],
]
const PEQUENOS := ["taza", "libro", "pergamino", "tintero", "jarron", "frasco", "vela", "plato", "cuenco"]
const MUEBLES := ["mesa", "estanteria", "caja", "barril", "caldero", "puesto", "silla", "fuente", "banco", "repisa"]
const PRIMER_PLANO := ["primer", "frente", "fg", "foreground", "delante", "overlay", "marco", "viñeta", "vineta"]
const DEBE_IR_DETRAS := ["arbol", "casa", "farol", "puesto", "ventana", "arbusto", "planta", "hongo", "raiz", "fuente", "mesa", "silla", "barril", "caja", "caldero", "estanteria", "puerta", "roca", "piedra", "hierba", "flor", "tronco", "estatua", "banco", "cartel"]

# Altura esperada en mundo [mín, máx] px (Vespera = 39). Orden: primero lo más específico.
const TABLA_ALTURA := [
	["arbol_gigante", 150.0, 700.0], ["farol_alto", 60.0, 110.0], ["farol", 40.0, 75.0],
	["puesto", 45.0, 100.0], ["estanteria", 45.0, 90.0], ["mesa", 18.0, 34.0], ["silla", 18.0, 34.0],
	["barril", 22.0, 40.0], ["caja", 14.0, 40.0], ["caldero", 18.0, 36.0], ["puerta", 55.0, 95.0],
	["fuente", 30.0, 110.0], ["hongo", 6.0, 34.0], ["arbusto", 14.0, 50.0], ["planta", 6.0, 45.0],
	["hierba", 4.0, 20.0], ["flor", 4.0, 20.0], ["jarron", 8.0, 22.0], ["taza", 3.0, 9.0],
	["libro", 3.0, 12.0], ["pergamino", 2.0, 12.0], ["tintero", 3.0, 10.0], ["vela", 4.0, 18.0],
	["frasco", 4.0, 26.0], ["casa", 60.0, 260.0], ["roca", 5.0, 60.0], ["piedra", 5.0, 60.0],
	["cartel", 20.0, 45.0], ["banco", 14.0, 30.0], ["estatua", 40.0, 120.0], ["arbol", 80.0, 400.0],
]

var _cache_img := {}
var _cache_used := {}

func _initialize() -> void:
	var todo := {}
	var md := PackedStringArray()
	md.append("# Auditoría automática Cap. 1 (generada por auditar_escenas.gd)\n")
	for nom in ESCENAS:
		var r := _auditar(nom)
		todo[nom] = r
		md.append(_md_escena(nom, r))
		print("[auditoria] %s: %d nodos, %d problemas" % [nom, r.resumen.nodos_analizados, r.problemas.size()])
	var f := FileAccess.open(SALIDA_JSON, FileAccess.WRITE)
	f.store_string(JSON.stringify(todo, "\t"))
	f.close()
	var g := FileAccess.open(SALIDA_MD, FileAccess.WRITE)
	g.store_string("\n".join(md))
	g.close()
	quit()

# ---------------------------------------------------------------------------------------------
func _auditar(nom: String) -> Dictionary:
	var ps: PackedScene = load(RUTA_ESCENAS % nom)
	var raiz: Node = ps.instantiate()
	var ctx := {
		"solidos": [] as Array,       # Rect2 mundo (tiles + StaticBody)
		"solidos_sb": [] as Array,    # StaticBody2D de props (solo sirven de apoyo, no de suelo/penetración)
		"visuales": [] as Array,      # Rect2 mundo de píxeles opacos de los tiles sólidos
		"nodos": [] as Array,          # inventario decorativo
		"parallax": [] as Array,
		"hijos_tilemap": [] as Array,
		"orden": 0,
		"tile_z": 0,
		"saltados_ocultos": 0,
	}
	_recoger(raiz, Transform2D.IDENTITY, 0, ctx, [])
	var solidos: Array = ctx.solidos
	var nodos: Array = ctx.nodos
	var problemas: Array = []

	# Apoyos de muebles (tope de sprites tipo mesa/estantería)
	var muebles: Array = []
	for n in nodos:
		if n.exento == "" and _contiene(n.nombre.to_lower() + n.prop.to_lower(), MUEBLES):
			muebles.append(n)

	for n in nodos:
		_evaluar_suelo(n, solidos, muebles, problemas, nodos, ctx.visuales, ctx.solidos_sb)
		_evaluar_origen(n, solidos, problemas)
		_evaluar_escala(n, problemas)
		_evaluar_capas(n, solidos, problemas)
	_evaluar_duplicados(nodos, problemas)
	_evaluar_inversion(nodos, problemas)
	for p in ctx.parallax:
		_evaluar_fondo(p, ctx.tile_z, problemas)
	for h in ctx.hijos_tilemap:
		problemas.append(_prob(h.ruta, "hijo_de_tilemap", "baja", h.pos, "Sprite2D hijo directo de TileMapLayer (orden %d)" % h.orden,
			"Mover a sprites/ (Node2D de decoración) para controlar el z/orden con el resto de props", "", null))

	var tipos := {}
	for p in problemas:
		tipos[p.tipo] = int(tipos.get(p.tipo, 0)) + 1
	var exentos := {}
	for n in nodos:
		if n.exento != "":
			exentos[n.exento] = int(exentos.get(n.exento, 0)) + 1
	var zs := {}
	for n in nodos:
		zs[str(n.z_eff)] = int(zs.get(str(n.z_eff), 0)) + 1
	var res := {
		"resumen": {
			"nodos_analizados": nodos.size(),
			"solidos": solidos.size(),
			"solidos_visuales": ctx.visuales.size(),
			"problemas_por_tipo": tipos,
			"exentos_por_motivo": exentos,
			"histograma_z_efectivo": zs,
			"ocultos_ignorados": ctx.saltados_ocultos,
		},
		"problemas": problemas,
		"nodos": nodos,
		"parallax": ctx.parallax,
	}
	raiz.free()
	return res

# ---------------------------------------------------------------------------------------------
# Recorrido
func _recoger(n: Node, xf_padre: Transform2D, z_padre: int, ctx: Dictionary, grupos_pad: Array) -> void:
	var xf := xf_padre
	var z := z_padre
	if n is Node2D:
		xf = xf_padre * (n as Node2D).transform
		if not (n as Node).get_class() == "TileMapLayer" or true:
			pass
	if n is CanvasItem:
		var ci := n as CanvasItem
		if ci.z_as_relative:
			z = z_padre + ci.z_index
		else:
			z = ci.z_index
	var ruta := _ruta(n)
	ctx.orden += 1
	var orden: int = ctx.orden

	# --- colisiones (siempre; el jugador/enemigos no aportan solidos)
	if n is TileMapLayer:
		var tm := n as TileMapLayer
		if n.is_in_group("tilemap") or (tm.tile_set != null and tm.tile_set.get_physics_layers_count() > 0):
			if n.name.to_lower().contains("techo"):
				pass
			else:
				ctx.tile_z = z
				_solidos_tilemap(tm, xf, ctx)
	elif n is StaticBody2D:
		var nl := n.name.to_lower()
		if not (nl.contains("muro") or nl.contains("pared") or nl.contains("bloqueo") or nl.contains("limite") or nl.contains("techo")):
			_solidos_static(n as StaticBody2D, xf, ctx)

	# --- saltos
	if n != null and n.get_parent() != null:
		for nm in NOMBRES_SALTAR:
			if n.name == nm:
				return
	for g in GRUPOS_SALTAR:
		if n.is_in_group(g):
			return
	for t in TIPOS_SALTAR:
		if n.is_class(t):
			if t == "Area2D":
				# las Area2D interactuables no son decoración, pero pueden contener sprites; seguimos
				break
			return
	if n is CanvasItem and not (n as CanvasItem).visible:
		ctx.saltados_ocultos += 1
		return

	if n.get_class() == "Parallax2D":
		ctx.parallax.append({"ruta": ruta, "z_eff": z, "orden": orden, "pos": _v(xf.origin)})
		return

	if n is Sprite2D or n is AnimatedSprite2D:
		var info: Variant = _info_sprite(n, xf, z, ruta, orden)
		if info != null:
			if n.get_parent() is TileMapLayer:
				ctx.hijos_tilemap.append({"ruta": ruta, "pos": _v(xf.origin), "orden": orden})
			ctx.nodos.append(info)

	for c in n.get_children():
		_recoger(c, xf if c is Node2D or true else Transform2D.IDENTITY, z, ctx, [])

func _ruta(n: Node) -> String:
	var partes: Array = []
	var cur := n
	while cur != null and cur.get_parent() != null:
		partes.push_front(String(cur.name))
		cur = cur.get_parent()
	if cur != null:
		partes.push_front(String(cur.name))
	return "/".join(partes)

func _v(v: Vector2) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1)]

# ---------------------------------------------------------------------------------------------
# Sólidos
func _solidos_tilemap(tm: TileMapLayer, xf: Transform2D, ctx: Dictionary) -> void:
	var ts := tm.tile_set
	if ts == null or ts.get_physics_layers_count() == 0:
		return
	for c in tm.get_used_cells():
		var td := tm.get_cell_tile_data(c)
		if td == null or td.get_collision_polygons_count(0) == 0:
			continue
		var centro := tm.map_to_local(c)
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for i in td.get_collision_polygons_count(0):
			for p in td.get_collision_polygon_points(0, i):
				mn = mn.min(p)
				mx = mx.max(p)
		var esquinas := [Vector2(mn.x, mn.y), Vector2(mx.x, mn.y), Vector2(mn.x, mx.y), Vector2(mx.x, mx.y)]
		var wmn := Vector2(INF, INF)
		var wmx := Vector2(-INF, -INF)
		for e in esquinas:
			var w: Vector2 = xf * (centro + e)
			wmn = wmn.min(w)
			wmx = wmx.max(w)
		ctx.solidos.append(Rect2(wmn, wmx - wmn))
		# rectángulo visual (píxeles opacos del tile)
		var vr := _rect_visual_tile(tm, c)
		if vr.size.x > 0:
			var a: Vector2 = xf * (centro + vr.position)
			var b: Vector2 = xf * (centro + vr.end)
			ctx.visuales.append(Rect2(a.min(b), (b - a).abs()))

func _rect_visual_tile(tm: TileMapLayer, c: Vector2i) -> Rect2:
	var sid := tm.get_cell_source_id(c)
	var ts := tm.tile_set
	if sid < 0 or not ts.has_source(sid):
		return Rect2()
	var src := ts.get_source(sid)
	if not (src is TileSetAtlasSource):
		return Rect2()
	var at := src as TileSetAtlasSource
	var ac := tm.get_cell_atlas_coords(c)
	if not at.has_tile(ac) or at.texture == null:
		return Rect2()
	var reg := at.get_tile_texture_region(ac)
	var u := _rect_usado(at.texture, reg)
	var td := tm.get_cell_tile_data(c)
	return Rect2(-reg.size / 2.0 + u.position - Vector2(td.texture_origin), u.size)

func _solidos_static(sb: StaticBody2D, xf: Transform2D, ctx: Dictionary) -> void:
	for c in sb.get_children():
		if c is CollisionShape2D and not (c as CollisionShape2D).disabled and c.shape is RectangleShape2D:
			var cxf: Transform2D = xf * (c as CollisionShape2D).transform
			var sz: Vector2 = c.shape.size
			if sz.x < 16.0:
				continue
			var a: Vector2 = cxf * (-sz / 2.0)
			var b: Vector2 = cxf * (sz / 2.0)
			var r := Rect2(a.min(b), (b - a).abs())
			ctx.solidos_sb.append(r)

# ---------------------------------------------------------------------------------------------
# Sprites
func _info_sprite(n: Node, xf: Transform2D, z: int, ruta: String, orden: int) -> Variant:
	var tex: Texture2D = null
	var centered := true
	var offset := Vector2.ZERO
	var region := Rect2()
	var usa_region := false
	var hf := 1
	var vf := 1
	var frame := 0
	var flip_v := false
	var mat: Material = (n as CanvasItem).material
	if n is Sprite2D:
		var s := n as Sprite2D
		tex = s.texture
		centered = s.centered
		offset = s.offset
		usa_region = s.region_enabled
		region = s.region_rect
		hf = s.hframes
		vf = s.vframes
		frame = s.frame
		flip_v = s.flip_v
	else:
		var a := n as AnimatedSprite2D
		if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation) and a.sprite_frames.get_frame_count(a.animation) > 0:
			tex = a.sprite_frames.get_frame_texture(a.animation, clampi(a.frame, 0, a.sprite_frames.get_frame_count(a.animation) - 1))
		centered = a.centered
		offset = a.offset
		flip_v = a.flip_v
	if tex == null:
		return null
	var tam_tex := tex.get_size()
	var sub: Rect2
	if usa_region:
		sub = region
	elif hf > 1 or vf > 1:
		var fs := Vector2(tam_tex.x / hf, tam_tex.y / vf)
		sub = Rect2(Vector2((frame % hf) * fs.x, (frame / hf) * fs.y), fs)
	else:
		sub = Rect2(Vector2.ZERO, tam_tex)
	var usado := _rect_usado(tex, sub)
	var origen_sub := offset - (sub.size / 2.0 if centered else Vector2.ZERO)
	var lr := Rect2(origen_sub + usado.position, usado.size)
	if flip_v:
		lr.position.y = origen_sub.y + sub.size.y - usado.position.y - usado.size.y
	var esq := [lr.position, Vector2(lr.end.x, lr.position.y), Vector2(lr.position.x, lr.end.y), lr.end]
	var wmn := Vector2(INF, INF)
	var wmx := Vector2(-INF, -INF)
	for e in esq:
		var w: Vector2 = xf * e
		wmn = wmn.min(w)
		wmx = wmx.max(w)
	var ruta_tex := tex.resource_path
	# Dueño: ancestro raíz de instancia de prop
	var prop := ""
	var cur := n
	while cur != null:
		if cur.scene_file_path != "" and cur.get_parent() != null:
			prop = cur.scene_file_path.get_file().get_basename()
			break
		cur = cur.get_parent()
	var aditivo := false
	if mat is CanvasItemMaterial and (mat as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
		aditivo = true
	var info := {
		"ruta": ruta,
		"nombre": String(n.name),
		"tipo": n.get_class(),
		"prop": prop,
		"textura": ruta_tex,
		"z_local": (n as CanvasItem).z_index,
		"z_relativo": (n as CanvasItem).z_as_relative,
		"z_eff": z,
		"orden": orden,
		"centrado": centered,
		"offset": _v(offset),
		"escala": [snappedf(xf.get_scale().x, 0.001), snappedf(xf.get_scale().y, 0.001)],
		"origen_mundo": _v(xf.origin),
		"base_mundo": [snappedf((wmn.x + wmx.x) / 2.0, 0.1), snappedf(wmx.y, 0.1)],
		"rect_mundo": [snappedf(wmn.x, 0.1), snappedf(wmn.y, 0.1), snappedf(wmx.x, 0.1), snappedf(wmx.y, 0.1)],
		"alto_mundo": snappedf(wmx.y - wmn.y, 0.1),
		"ancho_mundo": snappedf(wmx.x - wmn.x, 0.1),
		"aditivo": aditivo,
		"grupos": n.get_groups().map(func(g): return String(g)),
		"exento": "",
	}
	info.exento = _motivo_exento(info)
	info["objetivo"] = _calc_objetivo(n)
	return info

func _calc_objetivo(n: Node) -> Dictionary:
	# Nodo que conviene mover: raíz de instancia de prop (si el sprite vive en un prop) o el propio sprite
	var t: Node = n
	var cur := n
	while cur != null and cur.get_parent() != null:
		if cur.scene_file_path != "" and cur is Node2D:
			t = cur
			break
		cur = cur.get_parent()
	var xf := Transform2D.IDENTITY
	var up := t.get_parent()
	var cadena: Array = []
	while up != null:
		cadena.push_front(up)
		up = up.get_parent()
	for a in cadena:
		if a is Node2D:
			xf = xf * (a as Node2D).transform
	return {"ruta": _ruta(t), "pos_y": snappedf((t as Node2D).position.y, 0.01), "pos_x": snappedf((t as Node2D).position.x, 0.01),
		"escala_padre_y": xf.get_scale().y}

func _rect_usado(tex: Texture2D, sub: Rect2) -> Rect2:
	var key := "%s|%s" % [tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id()), str(sub)]
	if _cache_used.has(key):
		return _cache_used[key]
	var rid := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	var img: Image
	if _cache_img.has(rid):
		img = _cache_img[rid]
	else:
		img = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_cache_img[rid] = img
	var r := sub
	if img != null:
		var ri := Rect2i(sub).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		if ri.size.x > 0 and ri.size.y > 0:
			var sub_img := img.get_region(ri)
			var u := sub_img.get_used_rect()
			if u.size.x > 0 and u.size.y > 0:
				# afinar arriba/abajo ignorando píxeles casi transparentes (alpha < 0.25: sombras/halos tenues)
				var y0 := u.position.y
				var y1 := u.end.y - 1
				while y1 > y0 and not _fila_opaca(sub_img, y1, u.position.x, u.end.x):
					y1 -= 1
				while y0 < y1 and not _fila_opaca(sub_img, y0, u.position.x, u.end.x):
					y0 += 1
				u = Rect2i(u.position.x, y0, u.size.x, y1 - y0 + 1)
				r = Rect2(Vector2(u.position), Vector2(u.size))
			else:
				r = Rect2(Vector2.ZERO, Vector2(ri.size))
	else:
		r = Rect2(Vector2.ZERO, sub.size)
	_cache_used[key] = r
	return r

func _fila_opaca(im: Image, y: int, x0: int, x1: int) -> bool:
	for x in range(x0, x1):
		if im.get_pixel(x, y).a >= 0.25:
			return true
	return false

func _contiene(s: String, claves: Array) -> bool:
	for k in claves:
		if s.contains(k):
			return true
	return false

func _motivo_exento(n: Dictionary) -> String:
	var txt: String = (n.ruta + " " + n.prop + " " + n.textura.get_file()).to_lower()
	if "runas" in n.grupos or "runa" in n.grupos:
		return "efecto/flotante por diseño (grupo runas)"
	if n.aditivo:
		return "efecto/flotante por diseño (material aditivo = luz)"
	for e in EXENTOS:
		if _contiene(txt, e[0]):
			return e[1]
	return ""

# ---------------------------------------------------------------------------------------------
# Evaluaciones
func _prob(ruta: String, tipo: String, sev: String, pos: Variant, valor: String, sug: String, prop: String, nuevo: Variant) -> Dictionary:
	return {"ruta": ruta, "tipo": tipo, "severidad": sev, "posicion": pos, "valor": valor, "sugerencia": sug, "propiedad": prop, "valor_nuevo": nuevo}

func _superficie(x: float, y: float, solidos: Array) -> Dictionary:
	# Devuelve {estado: "dentro"|"debajo"|"nada", pen: float, gap: float, top: float}
	var dentro := false
	var top := INF
	for r in solidos:
		if x >= r.position.x - 0.01 and x <= r.end.x + 0.01 and y > r.position.y + 0.5 and y <= r.end.y + 0.01:
			dentro = true
			top = minf(top, r.position.y)
	if dentro:
		# subir mientras haya sólido contiguo encima
		var cambio := true
		while cambio:
			cambio = false
			for r in solidos:
				if x >= r.position.x - 0.01 and x <= r.end.x + 0.01 and r.position.y < top - 0.01 and r.end.y >= top - 0.6:
					top = r.position.y
					cambio = true
		return {"estado": "dentro", "pen": y - top, "gap": 0.0, "top": top}
	var best := INF
	for r in solidos:
		if x >= r.position.x - 0.01 and x <= r.end.x + 0.01 and r.position.y >= y - 0.5:
			best = minf(best, r.position.y)
	if best < INF:
		return {"estado": "debajo", "pen": 0.0, "gap": best - y, "top": best}
	return {"estado": "nada", "pen": 0.0, "gap": INF, "top": INF}

func _muestras_x(n: Dictionary) -> Array:
	var r: Array = n.rect_mundo
	var cx: float = n.base_mundo[0]
	var ancho: float = r[2] - r[0]
	if ancho > 24.0:
		return [cx, cx - ancho * 0.3, cx + ancho * 0.3]
	return [cx]

func _apoyo_sprite(n: Dictionary, todos: Array) -> String:
	var r: Array = n.rect_mundo
	var by: float = r[3]
	var w: float = maxf(r[2] - r[0], 1.0)
	for o in todos:
		if o == n or o.exento != "" or o.aditivo:
			continue
		if not _contiene((o.nombre + " " + o.prop).to_lower(), MUEBLES + ["corteza", "tronco", "pila"]):
			continue
		var q: Array = o.rect_mundo
		var ix := minf(r[2], q[2]) - maxf(r[0], q[0])
		if ix < w * 0.3:
			continue
		if q[1] >= by - 4.0 and q[1] <= by + 6.0 and q[3] > by:
			return o.ruta
	return ""

func _evaluar_suelo(n: Dictionary, solidos: Array, muebles: Array, problemas: Array, todos: Array, vis: Array, sb: Array) -> void:
	var nl: String = (n.nombre + " " + n.prop).to_lower()
	if n.exento != "":
		return
	var by: float = n.base_mundo[1]
	# elegimos la muestra con menor desviación
	var mejor := {}
	var mejor_dev := INF
	for x in _muestras_x(n):
		var s := _superficie(x, by, solidos)
		var dev := INF
		match s.estado:
			"dentro": dev = s.pen
			"debajo": dev = s.gap
		if dev < mejor_dev:
			mejor_dev = dev
			mejor = s
	if mejor.is_empty():
		mejor = {"estado": "nada", "pen": 0.0, "gap": INF, "top": INF}
	# objetos pequeños: pueden apoyarse en un mueble
	var apoyo_mueble := ""
	if _contiene(nl, PEQUENOS):
		var bx: float = n.base_mundo[0]
		for m in muebles:
			var mr: Array = m.rect_mundo
			if bx >= mr[0] - 2.0 and bx <= mr[2] + 2.0:
				var gap_m: float = mr[1] - by  # tope del mueble respecto a la base
				if absf(gap_m) <= 8.0 or (by >= mr[1] and by <= mr[3]):
					apoyo_mueble = m.ruta
					break
		if apoyo_mueble != "":
			n["apoyo"] = apoyo_mueble
			return
	var pos: Array = n.base_mundo
	var rt: String = n.ruta
	if mejor.estado != "dentro" or mejor.pen > TOL_HUNDE or (mejor.estado == "debajo" and mejor.gap > TOL_FLOTA):
		var ap := _apoyo_sprite(n, todos)
		if ap == "":
			for x in _muestras_x(n):
				var ssb := _superficie(x, by, sb)
				if (ssb.estado == "debajo" and ssb.gap <= TOL_FLOTA) or (ssb.estado == "dentro" and ssb.pen <= TOL_HUNDE):
					ap = "StaticBody2D de prop"
					break
		if ap != "":
			n["apoyo"] = ap
			return
	var tgt := _objetivo_mover(n)
	if mejor.estado == "nada":
		problemas.append(_prob(rt, "flotante", "alta", pos, "sin ningún sólido bajo la base (x=%.0f, y=%.0f)" % [pos[0], pos[1]],
			"Revisar: no hay suelo debajo. Reubicar sobre tile/plataforma o moverlo a la zona con suelo", "", null))
		return
	if mejor.estado == "debajo" and mejor.gap > TOL_FLOTA:
		var sev := "alta" if mejor.gap > 12.0 else "media"
		problemas.append(_prob(rt, "flotante", sev, pos, "hueco %.1f px entre la base (y=%.1f) y el suelo (y=%.1f)" % [mejor.gap, by, mejor.top],
			"%s.position.y += %.1f" % [tgt.ruta_rel, mejor.gap / tgt.escala_y], tgt.ruta + "|position.y", snappedf(tgt.pos_y + mejor.gap / tgt.escala_y, 0.1)))
	elif mejor.estado == "dentro" and mejor.pen > TOL_HUNDE:
		var sev2 := "alta" if mejor.pen > 14.0 else "media"
		problemas.append(_prob(rt, "hundido", sev2, pos, "%.1f px dentro del suelo (base y=%.1f, superficie y=%.1f)" % [mejor.pen, by, mejor.top],
			"%s.position.y -= %.1f" % [tgt.ruta_rel, mejor.pen / tgt.escala_y], tgt.ruta + "|position.y", snappedf(tgt.pos_y - mejor.pen / tgt.escala_y, 0.1)))
	n["gap_suelo"] = (mejor.gap if mejor.estado == "debajo" else (-mejor.pen if mejor.estado == "dentro" else null))
	# comparación con el suelo VISUAL (píxeles del tile), por si la colisión no coincide con el arte
	var okf: bool = not (mejor.estado == "nada" or (mejor.estado == "debajo" and mejor.gap > TOL_FLOTA) or (mejor.estado == "dentro" and mejor.pen > TOL_HUNDE))
	if okf and not vis.is_empty():
		var mv := {}
		var mdev := INF
		for x in _muestras_x(n):
			var sv := _superficie(x, by, vis)
			var dv := INF
			match sv.estado:
				"dentro": dv = sv.pen
				"debajo": dv = sv.gap
			if dv < mdev:
				mdev = dv
				mv = sv
		if not mv.is_empty():
			if mv.estado == "debajo" and mv.gap > 6.0 and mv.gap < 200.0:
				problemas.append(_prob(rt, "desfase_visual_suelo", "media", pos, "la colisión coincide pero el arte del suelo queda %.1f px más abajo (flota visualmente)" % mv.gap,
					"%s.position.y += %.1f" % [tgt.ruta_rel, mv.gap / tgt.escala_y], tgt.ruta + "|position.y", snappedf(tgt.pos_y + mv.gap / tgt.escala_y, 0.1)))
			elif mv.estado == "dentro" and mv.pen > 8.0:
				problemas.append(_prob(rt, "desfase_visual_suelo", "baja", pos, "el arte del suelo queda %.1f px más arriba (hundido visualmente)" % mv.pen,
					"%s.position.y -= %.1f" % [tgt.ruta_rel, mv.pen / tgt.escala_y], tgt.ruta + "|position.y", snappedf(tgt.pos_y - mv.pen / tgt.escala_y, 0.1)))

func _objetivo_mover(n: Dictionary) -> Dictionary:
	var t: Dictionary = n.objetivo
	return {"ruta": t.ruta, "ruta_rel": t.ruta, "escala_y": maxf(absf(float(t.escala_padre_y)), 0.0001), "pos_y": t.pos_y}

func _evaluar_origen(n: Dictionary, solidos: Array, problemas: Array) -> void:
	if n.exento != "" or not n.centrado:
		return
	if absf(n.offset[0]) > 0.5 or absf(n.offset[1]) > 0.5:
		return
	if n.alto_mundo < 10.0:
		return
	# origen cerca del suelo -> el sprite está centrado en el suelo en vez de apoyado
	var ox: float = n.origen_mundo[0]
	var oy: float = n.origen_mundo[1]
	var s := _superficie(ox, oy, solidos)
	var cerca := false
	var delta := 0.0
	if s.estado == "debajo" and s.gap <= 4.0:
		cerca = true
	elif s.estado == "dentro" and s.pen <= 4.0:
		cerca = true
	if cerca:
		delta = n.alto_mundo / 2.0
		problemas.append(_prob(n.ruta, "origen_centrado", "alta", n.base_mundo,
			"centered=true, offset=0, origen sobre el suelo (y=%.1f): mitad inferior (%.1f px) hundida" % [oy, delta],
			"centered=false y offset=(-ancho/2, -alto) (origen base-centro) o position.y -= %.1f" % delta, "", null))

func _evaluar_escala(n: Dictionary, problemas: Array) -> void:
	var nl: String = n.nombre.to_lower()
	if nl.begins_with("sprite"):
		nl = n.prop.to_lower()
	if n.exento != "" and n.exento.begins_with("efecto"):
		return
	var h: float = n.alto_mundo
	for fila in TABLA_ALTURA:
		if nl.contains(fila[0]):
			var mn: float = fila[1]
			var mx: float = fila[2]
			if h > mx * 1.15 or h < mn * 0.85:
				var objetivo := mx if h > mx else mn
				var f := objetivo / maxf(h, 0.01)
				problemas.append(_prob(n.ruta, "escala_desproporcionada", "alta" if (h > mx * 1.6 or h < mn * 0.5) else "media", n.base_mundo,
					"alto %.1f px (%.2f× Vespera); rango esperado %.0f–%.0f px (%s)" % [h, h / ALTO_VESPERA, mn, mx, fila[0]],
					"scale *= %.2f (≈ alto %.0f px)" % [f, objetivo], "escala_factor", snappedf(f, 0.01)))
			break
	# regla assets externos ×3 → escala 1/3
	if n.textura.begins_with("res://assets_externos"):
		var sx: float = absf(n.escala[0])
		var sy: float = absf(n.escala[1])
		if sx < 0.15 or sx > 0.5 or sy < 0.15 or sy > 0.5:
			problemas.append(_prob(n.ruta, "escala_externa_no_tercio", "baja", n.base_mundo,
				"textura externa (×3) con escala (%.3f, %.3f), fuera de 0.15-0.5 (regla 0.333)" % [sx, sy], "scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado", "", null))

func _evaluar_capas(n: Dictionary, solidos: Array, problemas: Array) -> void:
	var nl: String = (n.ruta + " " + n.prop).to_lower()
	var z: int = n.z_eff
	if n.exento.begins_with("efecto") or n.aditivo:
		return
	if z >= Z_JUGADOR:
		if _contiene(nl, PRIMER_PLANO):
			return
		var sev := "alta" if _contiene(nl, DEBE_IR_DETRAS) else "media"
		var nuevo_local: int = int(n.z_local) - (z - 1)
		problemas.append(_prob(n.ruta, "z_delante_de_vespera", sev, n.base_mundo,
			"z efectivo %d ≥ jugador %d (z_local=%d)" % [z, Z_JUGADOR, n.z_local],
			"z_index = %d (z efectivo 1, detrás de Vespera)" % nuevo_local, "z_index", nuevo_local))
	elif z < 0 and n.alto_mundo > 6.0 and n.exento == "":
		# tapado por tiles que dibujan en z=0
		var rm: Array = n.rect_mundo
		var area := maxf((rm[2] - rm[0]) * (rm[3] - rm[1]), 1.0)
		var solape := 0.0
		for r in solidos:
			var ix := minf(rm[2], r.end.x) - maxf(rm[0], r.position.x)
			var iy := minf(rm[3], r.end.y) - maxf(rm[1], r.position.y)
			if ix > 0 and iy > 0:
				solape += ix * iy
		if solape / area > 0.3:
			problemas.append(_prob(n.ruta, "tapado_por_tiles", "baja", n.base_mundo,
				"z efectivo %d < 0 y %.0f%% de su área cae sobre tiles sólidos (z 0)" % [z, 100.0 * minf(solape / area, 1.0)],
				"Si debe verse: z_index = %d (≥1); si es pared de fondo, ignorar" % (int(n.z_local) - z + 1), "z_index", int(n.z_local) - z + 1))

func _evaluar_fondo(p: Dictionary, tile_z: int, problemas: Array) -> void:
	if p.z_eff >= tile_z:
		problemas.append(_prob(p.ruta, "fondo_sobre_suelo", "alta", p.pos,
			"Parallax2D con z efectivo %d ≥ z de tiles (%d) y posterior en el árbol: se dibuja sobre el suelo" % [p.z_eff, tile_z],
			"z_index = -20 en el contenedor del fondo", "z_index", -20))

func _evaluar_duplicados(nodos: Array, problemas: Array) -> void:
	var vistos := {}
	for n in nodos:
		var k: String = "%s|%d|%d" % [n.textura, roundi(n.origen_mundo[0] / (TOL_DUP * 2.0)), roundi(n.origen_mundo[1] / (TOL_DUP * 2.0))]
		if vistos.has(k):
			var o: Dictionary = vistos[k]
			if absf(o.origen_mundo[0] - n.origen_mundo[0]) <= TOL_DUP and absf(o.origen_mundo[1] - n.origen_mundo[1]) <= TOL_DUP:
				problemas.append(_prob(n.ruta, "duplicado", "media", n.origen_mundo,
					"misma textura (%s) que %s a ≤%.0f px" % [n.textura.get_file(), o.ruta, TOL_DUP], "Eliminar uno de los dos (queue_free / borrar nodo)", "", null))
		else:
			vistos[k] = n

func _evaluar_inversion(nodos: Array, problemas: Array) -> void:
	var cand: Array = []
	for n in nodos:
		if n.exento == "" and n.alto_mundo >= 20.0 and not n.aditivo and n.z_eff < Z_JUGADOR:
			cand.append(n)
	var reportados := {}
	for i in cand.size():
		for j in range(i + 1, cand.size()):
			var a: Dictionary = cand[i]
			var b: Dictionary = cand[j]
			if a.z_eff != b.z_eff:
				continue
			var ra: Array = a.rect_mundo
			var rb: Array = b.rect_mundo
			var ix := minf(ra[2], rb[2]) - maxf(ra[0], rb[0])
			var iy := minf(ra[3], rb[3]) - maxf(ra[1], rb[1])
			if ix <= 2.0 or iy <= 2.0:
				continue
			var area_min := minf((ra[2] - ra[0]) * (ra[3] - ra[1]), (rb[2] - rb[0]) * (rb[3] - rb[1]))
			if ix * iy < area_min * 0.25:
				continue
			# a antes en árbol (detrás), b después (delante)
			var detras: Dictionary = a if a.orden < b.orden else b
			var delante: Dictionary = b if a.orden < b.orden else a
			# el de base más baja en pantalla (y mayor) debería ir delante
			if delante.base_mundo[1] < detras.base_mundo[1] - 4.0 and not reportados.has(delante.ruta):
				reportados[delante.ruta] = true
				problemas.append(_prob(delante.ruta, "orden_invertido", "baja", delante.base_mundo,
					"mismo z (%d) que %s y solape; se dibuja ENCIMA pese a tener la base más arriba (y %.0f vs %.0f)" % [delante.z_eff, detras.ruta, delante.base_mundo[1], detras.base_mundo[1]],
					"Mover %s antes que %s en el árbol, o z_index distinto / y_sort_enabled en el contenedor" % [delante.ruta, detras.ruta], "", null))

# ---------------------------------------------------------------------------------------------
func _md_escena(nom: String, r: Dictionary) -> String:
	var s := PackedStringArray()
	s.append("\n## %s\n" % nom)
	s.append("Nodos: %d · sólidos: %d · problemas: %d\n" % [r.resumen.nodos_analizados, r.resumen.solidos, r.problemas.size()])
	s.append("| Nodo | Tipo | Sev | Posición | Valor | Sugerencia |\n|---|---|---|---|---|---|")
	for p in r.problemas:
		s.append("| `%s` | %s | %s | %s | %s | %s |" % [p.ruta, p.tipo, p.severidad, str(p.posicion), p.valor, p.sugerencia])
	return "\n".join(s)
