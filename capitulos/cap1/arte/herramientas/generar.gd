extends SceneTree
## Genera TileSets, parallax, props y muestras del capitulo 1.
## godot --headless --path /home/cachy/aetheria --script res://capitulos/cap1/arte/herramientas/generar.gd
## Antes: python3 -I herramientas/preparar_texturas.py (+ godot --headless --import).
## Escala del mundo: assets x3 -> sprites a 1/3 (tile 16 px). Vespera ~39 px.
const E := "res://assets_externos/cap1/"
const A := "res://capitulos/cap1/arte/"
const T := "res://capitulos/cap1/arte/texturas/"
const K := 1.0 / 3.0
## Parallax2D coloca la capa respecto a la esquina sup-izq de la pantalla: p = Y_deseada + TOPLEFT_Y*(1-scroll_y).
## Medido: Parallax2D usa tl_y = cam_y - alto_viewport/2 (648/2) sin dividir por zoom; con Vespera quieta cam_y=-39 -> -363.
const TOPLEFT_Y := -363.0
const VESPERA := "res://personajes_scenes/POR REINOS/Lumenar/vespera/vespera.tscn"
const SIDES := [TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_LEFT_SIDE]

func _init() -> void:
	for d in ["tilesets", "fondos", "props", "muestras"]:
		DirAccess.make_dir_recursive_absolute(A + d)
	var ts_b := ts_bosque("bosque", Color(0.3, 0.9, 0.8))
	var ts_m := ts_bosque("bosque_marchito", Color(0.6, 0.65, 0.7))
	var ts_l := ts_lumenar()
	var ts_c := ts_cabana()
	guardar_res(ts_b, A + "tilesets/ts_bosque.tres")
	guardar_res(ts_m, A + "tilesets/ts_bosque_marchito.tres")
	guardar_res(ts_l, A + "tilesets/ts_lumenar.tres")
	guardar_res(ts_c, A + "tilesets/ts_cabana.tres")
	fondos()
	props()
	muestras()
	print("generar.gd: OK")
	quit()

# ---------------------------------------------------------------- utilidades
func guardar_res(r: Resource, ruta: String) -> void:
	var e := ResourceSaver.save(r, ruta)
	if e != OK: push_error("No se pudo guardar " + ruta)

func own(n: Node, raiz: Node) -> void:
	for c in n.get_children():
		c.owner = raiz
		if c.scene_file_path == "":
			own(c, raiz)

func guardar_escena(raiz: Node, ruta: String) -> void:
	own(raiz, raiz)
	var ps := PackedScene.new()
	if ps.pack(raiz) != OK: push_error("pack fallo " + ruta)
	if ResourceSaver.save(ps, ruta) != OK: push_error("save fallo " + ruta)
	raiz.free()

func tex(ruta: String) -> Texture2D:
	return load(ruta) as Texture2D

func nodo(tipo: String, nombre: String, padre: Node = null) -> Node:
	var n: Node = ClassDB.instantiate(tipo)
	n.name = nombre
	if padre: padre.add_child(n)
	return n

# ---------------------------------------------------------------- tilesets
func nuevo_ts() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)  # misma capa que el suelo del jugador (CharacterBody2D por defecto: layer 1 / mask 1)
	ts.set_physics_layer_collision_mask(0, 1)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_SIDES)
	ts.add_terrain(0)
	ts.set_terrain_name(0, 0, "suelo")
	return ts

func nueva_fuente(ts: TileSet, ruta: String) -> TileSetAtlasSource:
	var s := TileSetAtlasSource.new()
	s.texture = tex(ruta)
	s.texture_region_size = Vector2i(16, 16)
	ts.add_source(s)
	return s

## tipo: "top" (suelo con borde superior), "cuerpo", "plataforma" (one-way, grosor g), "decor" (sin colision)
func tile(s: TileSetAtlasSource, c: Vector2i, tipo: String, grosor := 5, alt := 0) -> void:
	if not s.has_tile(c): s.create_tile(c)
	if alt > 0 and not s.has_alternative_tile(c, alt):
		s.create_alternative_tile(c, alt)
	var td := s.get_tile_data(c, alt)
	if tipo == "decor": return
	td.add_collision_polygon(0)
	if tipo == "plataforma":
		td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, -8 + grosor), Vector2(-8, -8 + grosor)]))
		td.set_collision_polygon_one_way(0, 0, true)
		td.set_collision_polygon_one_way_margin(0, 0, 1.0)
		return
	td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	td.terrain_set = 0
	td.terrain = 0
	for side in SIDES:
		td.set_terrain_peering_bit(side, -1 if (tipo == "top" and side == TileSet.CELL_NEIGHBOR_TOP_SIDE) else 0)

func decor_todo(s: TileSetAtlasSource, excluir: Array = []) -> void:
	var img := s.texture.get_image()
	for y in img.get_height() / 16:
		for x in img.get_width() / 16:
			var c := Vector2i(x, y)
			if c in excluir: continue
			if not img.get_region(Rect2i(x * 16, y * 16, 16, 16)).is_invisible():
				tile(s, c, "decor")

func ts_bosque(prefijo: String, color: Color) -> TileSet:
	var ts := nuevo_ts()
	ts.set_terrain_color(0, 0, color)
	var a := nueva_fuente(ts, T + "tiles/%s_a.png" % prefijo)   # source 0: suelo
	for x in range(6, 11): tile(a, Vector2i(x, 2), "top")
	tile(a, Vector2i(6, 3), "cuerpo")
	decor_todo(a, [Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2), Vector2i(10, 2), Vector2i(6, 3)])
	var b := nueva_fuente(ts, T + "tiles/%s_b.png" % prefijo)   # source 1: plataformas finas y decor
	for x in range(4, 7): tile(b, Vector2i(x, 0), "plataforma", 5)
	decor_todo(b, [Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0)])
	return ts

func ts_lumenar() -> TileSet:
	var ts := nuevo_ts()
	ts.set_terrain_color(0, 0, Color(0.7, 0.75, 1.0))
	var c := nueva_fuente(ts, T + "tiles/lumenar_calle.png")      # source 0: calle
	tile(c, Vector2i(8, 0), "top"); tile(c, Vector2i(9, 0), "top")
	tile(c, Vector2i(8, 1), "cuerpo"); tile(c, Vector2i(9, 1), "cuerpo")
	tile(c, Vector2i(8, 4), "plataforma", 10); tile(c, Vector2i(9, 4), "plataforma", 10)
	decor_todo(c, [Vector2i(8, 0), Vector2i(9, 0), Vector2i(8, 1), Vector2i(9, 1), Vector2i(8, 4), Vector2i(9, 4)])
	var f := nueva_fuente(ts, T + "tiles/lumenar_fachadas.png")   # source 1: fachadas/techos (decor) + vigas de madera one-way
	tile(f, Vector2i(17, 5), "plataforma", 7); tile(f, Vector2i(18, 5), "plataforma", 7)
	decor_todo(f, [Vector2i(17, 5), Vector2i(18, 5)])
	return ts

func ts_cabana() -> TileSet:
	var ts := nuevo_ts()
	ts.set_terrain_color(0, 0, Color(0.6, 0.35, 0.5))
	var s := nueva_fuente(ts, T + "tiles/cabana_suelo.png")       # source 0: suelo de piedra 2x2 celdas
	tile(s, Vector2i(0, 0), "top"); tile(s, Vector2i(1, 0), "top")
	tile(s, Vector2i(0, 1), "cuerpo"); tile(s, Vector2i(1, 1), "cuerpo")
	tile(s, Vector2i(0, 0), "plataforma", 6, 1)   # alternativa 1 = plataforma one-way
	tile(s, Vector2i(1, 0), "plataforma", 6, 1)
	var p := nueva_fuente(ts, T + "tiles/cabana_pared.png")        # source 1: pared (decor)
	decor_todo(p)
	return ts

# ---------------------------------------------------------------- parallax
func capa(padre: Node, nombre: String, ruta: String, escala: float, scroll: Vector2, sup_izq: Vector2, alfa := 1.0, auto := Vector2.ZERO) -> Parallax2D:
	var t := tex(ruta)
	var p := nodo("Parallax2D", nombre, padre) as Parallax2D
	p.scroll_scale = scroll
	p.repeat_size = Vector2(t.get_width() * escala, 0)
	p.autoscroll = auto
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.modulate.a = alfa
	# Copias a -2..+2 periodos (el repeat interno de Parallax2D no repinta bien en subviewports/ventanas anchas)
	for k in range(-2, 3):
		var s := nodo("Sprite2D", "Sprite2D" if k == 0 else "Copia%d" % k, p) as Sprite2D
		s.texture = t
		s.centered = false
		s.position = sup_izq + Vector2(0, -TOPLEFT_Y * (1.0 - scroll.y)) + Vector2(k * t.get_width() * escala, 0)
		s.scale = Vector2(escala, escala)
	return p

func fondos() -> void:
	for b in ["bosque", "bosque_marchito"]:
		var r := Node2D.new(); r.name = "ParallaxBosque" if b == "bosque" else "ParallaxBosqueMarchito"
		var e: String = E + str(b) + "/parallax_bosque_%d.png"
		# Suelo del mundo en y=0; camara ~ y=-35, zoom 2.6 (vista 443x249). Escalas 0.5 (lejos) y 1/3 (cerca).
		capa(r, "Cielo", e % 1, 0.5, Vector2(0.02, 0.01), Vector2(-252, -175))
		capa(r, "Colinas", e % 2, 0.5, Vector2(0.08, 0.04), Vector2(-252, -236))
		capa(r, "ArbolesLejanos", e % 3, 0.5, Vector2(0.2, 0.1), Vector2(-144, -251), 0.9)
		capa(r, "ArbolesGrandes", e % 4, 0.5, Vector2(0.4, 0.2), Vector2(-288, -238))
		capa(r, "Siluetas", e % 5, K, Vector2(0.65, 0.3), Vector2(-168, -182), 0.5)
		guardar_escena(r, A + "fondos/parallax_%s.tscn" % b)
	# Lumenar: calle + colina
	var r := Node2D.new(); r.name = "ParallaxLumenar"
	var e: String = E + "lumenar/"
	capa(r, "Cielo", e + "parallax_lumenar_1.png", 0.5, Vector2(0.02, 0.01), Vector2(-288, -230))
	capa(r, "Nubes", e + "nubes.png", 0.15, Vector2(0.06, 0.02), Vector2(-120, -150), 0.7, Vector2(-3, 0))
	var sk := capa(r, "SkylineLejano", T + "skyline_lumenar.png", 0.5, Vector2(0.15, 0.08), Vector2(-288, -180))
	halos_skyline(sk)
	capa(r, "CiudadLejana", e + "parallax_lumenar_2.png", K, Vector2(0.3, 0.15), Vector2(-192, -160))
	guardar_escena(r, A + "fondos/parallax_lumenar.tscn")
	# Cabana: pared interior (zoom 3.2, vista 360x202)
	var c := Node2D.new(); c.name = "FondoCabana"
	var w := nodo("Sprite2D", "Pared", c) as Sprite2D
	w.texture = tex(T + "tiles/cabana_pared.png")
	w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.centered = false
	w.region_enabled = true
	w.region_rect = Rect2(0, 0, 1024, 512)
	w.position = Vector2(-256, -352)
	var viga := tex(E + "cabana/viga_0.png")
	for x in [-120.0, 200.0, 520.0]:
		var v := nodo("Sprite2D", "Viga", c) as Sprite2D
		v.texture = viga; v.centered = false; v.scale = Vector2(K, K)
		v.position = Vector2(x, -viga.get_height() * K)
		v.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	guardar_escena(c, A + "fondos/fondo_cabana.tscn")

func material_add() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

func halo(padre: Node, nombre: String, color: String, tam: int, pos: Vector2, escala: float, alfa := 0.8, pulso := true) -> Sprite2D:
	var h := nodo("Sprite2D", nombre, padre) as Sprite2D
	h.texture = tex(E + "efectos/halo_%s_%d.png" % [color, tam])
	h.material = material_add()
	h.position = pos
	h.scale = Vector2(escala, escala)
	h.modulate.a = alfa
	h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if pulso: h.set_script(load(A + "props/luz_pulso.gd"))
	return h

func halos_skyline(p: Parallax2D) -> void:
	var img := tex(T + "skyline_lumenar.png").get_image()
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var elegidos: Array[Vector2] = []
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x + 1, y + 1)
			if c.a > 0.5 and c.r > 0.9 and c.g > 0.55 and c.b < 0.5 and rng.randf() < 0.35:
				var ok := true
				for q in elegidos:
					if q.distance_to(Vector2(x, y)) < 45: ok = false; break
				if ok: elegidos.append(Vector2(x, y))
	var i := 0
	for q in elegidos:
		var h := halo(p, "HaloVentana%d" % i, "dorado", 64, q * 0.5 + Vector2(-288, -180 - TOPLEFT_Y * 0.92), 0.2, 0.7)
		h.set("velocidad", rng.randf_range(0.8, 2.0))
		i += 1
	halo(p, "HaloPalacio", "dorado", 128, Vector2(188 * 3 * 0.5 - 288 + 1, -180 - TOPLEFT_Y * 0.92 + 14 * 3 * 0.5), 0.5, 0.8)

# ---------------------------------------------------------------- props
func centroides(t: Texture2D, pred: Callable, n: int, y_max := 1.0) -> Array[Vector2]:
	var img := t.get_image()
	var w := img.get_width(); var h := int(img.get_height() * y_max)
	var res: Array[Vector2] = []
	for b in n:
		var sx := 0.0; var sy := 0.0; var cnt := 0
		for y in h:
			for x in range(w * b / n, w * (b + 1) / n):
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and pred.call(c):
					sx += x; sy += y; cnt += 1
		res.append(Vector2(sx / cnt, sy / cnt) if cnt > 0 else Vector2(w * (b + 0.5) / n, h * 0.5))
	return res

func es_dorado(c: Color) -> bool: return c.r > 0.9 and c.g > 0.7 and c.b < 0.65
func es_teal(c: Color) -> bool: return c.g > 0.65 and c.b > 0.5 and c.r < 0.55

## Crea un prop con el origen en la base-centro del sprite. halos: [{p: Vector2 (px de textura), c: "dorado", t: 128, e: 0.4, a: 0.8}]
func prop(nombre: String, ruta: String, halos_def: Array = [], grupos: Array[String] = [], extra: Callable = Callable()) -> Node2D:
	var t := tex(ruta)
	var r := Node2D.new(); r.name = nombre.to_pascal_case()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s := nodo("Sprite2D", "Sprite2D", r) as Sprite2D
	s.texture = t
	s.centered = false
	s.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
	s.scale = Vector2(K, K)
	var i := 0
	for h in halos_def:
		var pos := (h.p as Vector2 + Vector2(-t.get_width() / 2.0, -t.get_height())) * K
		halo(r, "Halo" + ("" if i == 0 else str(i)), h.c, h.t, pos, h.e, h.get("a", 0.8))
		i += 1
	for g in grupos: r.add_to_group(g, true)
	if extra.is_valid(): extra.call(r)
	return r

func props() -> void:
	var cab := E + "cabana/"; var lum := E + "lumenar/"; var bos := E + "bosque/"
	var def := {}
	# Lumenar
	var tf := tex(lum + "farol.png")
	var fl := centroides(tf, es_dorado, 3, 0.4)
	var hf: Array = []
	for q in fl: hf.append({"p": q, "c": "dorado", "t": 128, "e": 0.3, "a": 0.75})
	guardar_escena(prop("farol", lum + "farol.png", hf, ["luces_ciudad"]), A + "props/farol.tscn")
	var ta := tex(lum + "farol_alto.png")
	guardar_escena(prop("farol_alto", lum + "farol_alto.png", [{"p": centroides(ta, es_dorado, 1, 0.2)[0], "c": "dorado", "t": 128, "e": 0.45}], ["luces_ciudad"]), A + "props/farol_alto.tscn")
	guardar_escena(prop("ventana_dorada", lum + "ventana_dorada.png", [{"p": Vector2(48, 96), "c": "dorado", "t": 128, "e": 0.55, "a": 0.6}], ["luces_ciudad"]), A + "props/ventana_dorada.tscn")
	var tfu := tex(lum + "fuente.png")
	var cf := centroides(tfu, es_teal, 1)[0]
	guardar_escena(prop("fuente", lum + "fuente.png", [{"p": cf, "c": "teal", "t": 128, "e": 0.7, "a": 0.7}, {"p": cf + Vector2(0, 90), "c": "teal", "t": 128, "e": 0.5, "a": 0.5}]), A + "props/fuente.tscn")
	guardar_escena(prop("puesto_mercado", lum + "puesto_mercado.png"), A + "props/puesto_mercado.tscn")
	# Cabana
	var tc := tex(cab + "caldero.png")
	guardar_escena(prop("caldero", cab + "caldero.png", [{"p": centroides(tc, es_teal, 1, 0.6)[0], "c": "teal", "t": 64, "e": 0.55}]), A + "props/caldero.tscn")
	guardar_escena(estanteria(), A + "props/estanteria_frascos.tscn")
	guardar_escena(prop("mesa", cab + "mesa.png"), A + "props/mesa.tscn")
	guardar_escena(prop("silla", cab + "silla.png"), A + "props/silla.tscn")
	guardar_escena(prop("barril", cab + "barril.png"), A + "props/barril.tscn")
	guardar_escena(cajas(), A + "props/cajas.tscn")
	# Bosque
	guardar_escena(prop("arbol_gigante", bos + "arbol_gigante.png"), A + "props/arbol_gigante.tscn")
	guardar_escena(prop("arbol_gigante_marchito", E + "bosque_marchito/arbol_gigante.png"), A + "props/arbol_gigante_marchito.tscn")
	var th := tex(bos + "hongo_luminoso.png")
	guardar_escena(prop("hongo_luminoso", bos + "hongo_luminoso.png", [{"p": Vector2(34, 36), "c": "teal", "t": 64, "e": 0.8, "a": 1.0}]), A + "props/hongo_luminoso.tscn")
	guardar_escena(prop("raiz_plateada", E + "bosque_marchito/raices.png", [{"p": Vector2(275, 90), "c": "teal", "t": 128, "e": 0.55, "a": 0.35}]), A + "props/raiz_plateada.tscn")
	# Runa flotante
	var r := Node2D.new(); r.name = "RunaFlotante"
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.set_script(load(A + "props/runa_flotante.gd"))
	var fl2 := nodo("Node2D", "Flota", r)
	halo(fl2, "Halo", "violeta", 64, Vector2.ZERO, 0.5, 0.8)
	var s := nodo("Sprite2D", "Sprite2D", fl2) as Sprite2D
	s.texture = tex(E + "efectos/runas/runa_1.png")
	s.scale = Vector2(K, K)
	r.add_to_group("runas", true)
	guardar_escena(r, A + "props/runa_flotante.tscn")

func estanteria() -> Node2D:
	var r := prop("estanteria_frascos", E + "cabana/estanteria.png")
	var pociones := ["teal", "magenta", "dorada", "magenta", "teal", "dorada", "teal", "dorada", "magenta"]
	var tops := [45, 87, 129]
	var xs := [40, 78, 118]
	var halos := {"teal": "teal", "dorada": "dorado", "magenta": "violeta"}
	var k := 0
	for fila in 3:
		for col in 3:
			var tipo: String = pociones[k]; k += 1
			var t := tex(E + "cabana/pocion_%s.png" % tipo)
			var s := nodo("Sprite2D", "Pocion%d" % k, r) as Sprite2D
			s.texture = t; s.centered = false; s.scale = Vector2(K, K)
			var px := Vector2(xs[col] - 96, tops[fila] - 27 - 186)
			s.position = px * K
			if fila != 1 or col != 1:
				halo(r, "HaloPocion%d" % k, halos[tipo], 64, (px + Vector2(10, 14)) * K, 0.16, 0.55)
	return r

func cajas() -> Node2D:
	var r := Node2D.new(); r.name = "Cajas"
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var a := tex(E + "cabana/caja_madera.png"); var b := tex(E + "cabana/caja.png")
	var s1 := nodo("Sprite2D", "CajaGrande", r) as Sprite2D
	s1.texture = a; s1.centered = false; s1.scale = Vector2(K, K); s1.position = Vector2(-a.get_width() * 0.5, -a.get_height()) * K
	var s2 := nodo("Sprite2D", "CajaChica", r) as Sprite2D
	s2.texture = b; s2.centered = false; s2.scale = Vector2(K, K); s2.position = Vector2(a.get_width() * 0.5 - 5, -b.get_height()) * K
	var s3 := nodo("Sprite2D", "CajaApilada", r) as Sprite2D
	s3.texture = b; s3.centered = false; s3.scale = Vector2(K, K); s3.position = Vector2(-b.get_width() * 0.5 - 12, -a.get_height() - b.get_height() + 6) * K
	return r

# ---------------------------------------------------------------- muestras
func inst(ruta: String, padre: Node, pos: Vector2, nombre := "") -> Node2D:
	var n := (load(ruta) as PackedScene).instantiate() as Node2D
	if nombre != "": n.name = nombre
	n.position = pos
	padre.add_child(n)
	return n

func suelo_terreno(m: TileMapLayer, x0: int, x1: int, filas: int) -> void:
	var celdas: Array[Vector2i] = []
	for x in range(x0, x1):
		for y in filas: celdas.append(Vector2i(x, y))
	m.set_cells_terrain_connect(celdas, 0, 0)

func base_muestra(nombre: String, ts_ruta: String, fondo: String) -> Array:
	var r := Node2D.new(); r.name = nombre
	if fondo != "":
		var f := inst(fondo, r, Vector2.ZERO, "Fondo")
	var m := nodo("TileMapLayer", "Suelo", r) as TileMapLayer
	m.tile_set = load(ts_ruta)
	m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	m.add_to_group("tilemap", true)
	var cont := nodo("Node2D", "Props", r)
	return [r, m, cont]

func muestras() -> void:
	var P := A + "props/"
	# --- bosque / marchito
	for b in ["bosque", "bosque_marchito"]:
		var x := base_muestra("Muestra" + b.to_pascal_case(), A + "tilesets/ts_%s.tres" % b, A + "fondos/parallax_%s.tscn" % b)
		var r: Node2D = x[0]; var m: TileMapLayer = x[1]; var c: Node2D = x[2]
		suelo_terreno(m, 0, 60, 3)
		for cx in range(12, 17): m.set_cell(Vector2i(cx, -3), 1, Vector2i(4 + (cx % 3), 0))
		for cx in range(24, 28): m.set_cell(Vector2i(cx, -5), 1, Vector2i(4 + (cx % 3), 0))
		for cx in range(36, 40): m.set_cell(Vector2i(cx, -3), 1, Vector2i(5, 0))
		inst(P + ("arbol_gigante.tscn" if b == "bosque" else "arbol_gigante_marchito.tscn"), c, Vector2(330, 4))
		inst(P + "hongo_luminoso.tscn", c, Vector2(180, 0)); inst(P + "hongo_luminoso.tscn", c, Vector2(530, 0))
		inst(P + "runa_flotante.tscn", c, Vector2(130, -44)).set("variante", 3)
		if b == "bosque_marchito": inst(P + "raiz_plateada.tscn", c, Vector2(440, 2))
		inst(VESPERA, r, Vector2(112, -2), "Vespera")
		guardar_escena(r, A + "muestras/muestra_%s.tscn" % b)
	# --- lumenar
	var x := base_muestra("MuestraLumenar", A + "tilesets/ts_lumenar.tres", A + "fondos/parallax_lumenar.tscn")
	var r: Node2D = x[0]; var m: TileMapLayer = x[1]; var c: Node2D = x[2]
	suelo_terreno(m, 0, 60, 3)
	for cx in range(14, 18): m.set_cell(Vector2i(cx, -3), 0, Vector2i(8 + (cx % 2), 4))
	for cx in range(26, 30): m.set_cell(Vector2i(cx, -4), 1, Vector2i(17 + (cx % 2), 5))
	var casa := nodo("Sprite2D", "CasaA", c) as Sprite2D
	casa.texture = tex(E + "lumenar/casa_a.png"); casa.centered = false; casa.scale = Vector2(K, K)
	casa.offset = Vector2(-casa.texture.get_width() / 2.0, -casa.texture.get_height()); casa.position = Vector2(560, 0); casa.z_index = -1
	inst(P + "ventana_dorada.tscn", c, Vector2(545, -30)).z_index = 0
	inst(P + "farol.tscn", c, Vector2(220, 0)); inst(P + "farol_alto.tscn", c, Vector2(380, 0))
	inst(P + "fuente.tscn", c, Vector2(740, 0)); inst(P + "puesto_mercado.tscn", c, Vector2(90, 0))
	inst(P + "barril.tscn", c, Vector2(470, 0)); inst(P + "cajas.tscn", c, Vector2(500, 0))
	inst(VESPERA, r, Vector2(140, -2), "Vespera")
	guardar_escena(r, A + "muestras/muestra_lumenar.tscn")
	# --- cabana
	x = base_muestra("MuestraCabana", A + "tilesets/ts_cabana.tres", A + "fondos/fondo_cabana.tscn")
	r = x[0]; m = x[1]; c = x[2]
	var celdas: Array[Vector2i] = []
	for cx in range(0, 40):
		for cy in 2: celdas.append(Vector2i(cx, cy))
	m.set_cells_terrain_connect(celdas, 0, 0)
	for cx in range(8, 12): m.set_cell(Vector2i(cx, -3), 0, Vector2i(cx % 2, 0), 1)
	inst(P + "estanteria_frascos.tscn", c, Vector2(40, 0)); inst(P + "mesa.tscn", c, Vector2(130, 0))
	inst(P + "silla.tscn", c, Vector2(175, 0)); inst(P + "caldero.tscn", c, Vector2(225, 0))
	inst(P + "barril.tscn", c, Vector2(280, 0)); inst(P + "cajas.tscn", c, Vector2(330, 0))
	inst(VESPERA, r, Vector2(90, -2), "Vespera")
	guardar_escena(r, A + "muestras/muestra_cabana.tscn")
