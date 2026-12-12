extends Node
## Genera c1_e2_sendero.tscn y c1_e3_bosque_marchito.tscn (blockout + decoracion). Despues la .tscn es la fuente de verdad.
## godot --headless --path /home/cachy/aetheria res://capitulos/cap1/escenas/herramientas/e2_e3_generar.tscn   (necesita autoloads: por eso es escena)
## OJO: regenerar SOBRESCRIBE las escenas; no lo uses si ya las editaste a mano.
const BASE := "res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn"
const ARTE := "res://capitulos/cap1/arte/"
const EXT := "res://assets_externos/cap1/"
const ESC := "res://capitulos/cap1/escenas/"
const VESPERA := "res://personajes_scenes/POR REINOS/Lumenar/vespera/vespera.tscn"
const K := 1.0 / 3.0
const COLS := 160   # 2560 px

var raiz: Node
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 20260511
	gen_e2()
	gen_e3()
	print("e2_e3_generar: OK")
	get_tree().quit()

# ------------------------------------------------------------------ utilidades
func add(padre: Node, n: Node, nombre := "") -> Node:
	if nombre != "": n.name = nombre
	padre.add_child(n)
	n.owner = raiz
	return n

func inst(padre: Node, ruta: String, nombre: String, pos: Vector2, esc := 1.0, z := 0) -> Node2D:
	var n := (load(ruta) as PackedScene).instantiate() as Node2D
	add(padre, n, nombre)
	n.position = pos
	n.scale = Vector2(esc, esc)
	n.z_index = z
	return n

## Sprite con origen base-centro, escala 1/3 * mult.
func spr(padre: Node, nombre: String, ruta: String, pos: Vector2, mult := 1.0, z := 0, flip := false) -> Sprite2D:
	var t := load(ruta) as Texture2D
	var s := Sprite2D.new()
	add(padre, s, nombre)
	s.texture = t
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
	s.scale = Vector2(K * mult, K * mult)
	s.position = pos
	s.z_index = z
	s.flip_h = flip
	return s

func nodo(padre: Node, tipo: String, nombre: String, pos := Vector2.ZERO) -> Node:
	var n: Node = ClassDB.instantiate(tipo)
	add(padre, n, nombre)
	if n is Node2D: n.position = pos
	return n

func caja_estatica(padre: Node, nombre: String, pos: Vector2, tam: Vector2) -> StaticBody2D:
	var sb := nodo(padre, "StaticBody2D", nombre, pos) as StaticBody2D
	var cs := nodo(sb, "CollisionShape2D", "CollisionShape2D") as CollisionShape2D
	var r := RectangleShape2D.new(); r.size = tam
	cs.shape = r
	return sb

func area_caja(padre: Node, nombre: String, pos: Vector2, tam: Vector2, script := "") -> Area2D:
	var a := nodo(padre, "Area2D", nombre, pos) as Area2D
	if script != "": a.set_script(load(script))
	var cs := nodo(a, "CollisionShape2D", "CollisionShape2D") as CollisionShape2D
	var r := RectangleShape2D.new(); r.size = tam
	cs.shape = r
	return a

func marcador(padre: Node, nombre: String, pos: Vector2) -> Marker2D:
	return nodo(padre, "Marker2D", nombre, pos) as Marker2D

func nuevo_nivel(nombre: String) -> Node:
	var r := (load(BASE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	r.name = nombre
	raiz = r
	return r

func guardar(r: Node, ruta: String) -> void:
	var ps := PackedScene.new()
	if ps.pack(r) != OK: push_error("pack fallo " + ruta)
	if ResourceSaver.save(ps, ruta) != OK: push_error("save fallo " + ruta)
	r.free()

## Alturas por columna (en tiles) desde tramos [c0, c1, h] (c1 inclusive).
func alturas(tramos: Array) -> Array:
	var h := []
	h.resize(COLS)
	h.fill(0)
	for t in tramos:
		for c in range(t[0], t[1] + 1):
			h[c] = t[2]
	return h

func superficie(h: Array, x: float) -> float:
	return -float(h[clampi(int(x / 16.0), 0, COLS - 1)]) * 16.0

func capa_suelo(padre: Node, nombre: String, tileset: String, h: Array, plataformas: Array, grupo := true) -> TileMapLayer:
	var l := nodo(padre, "TileMapLayer", nombre) as TileMapLayer
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.tile_set = load(ARTE + "tilesets/" + tileset) as TileSet
	if grupo: l.add_to_group("tilemap", true)
	for cx in COLS:
		var alt: int = h[cx]
		l.set_cell(Vector2i(cx, -alt), 0, Vector2i(6 + ((cx * 7 + cx / 3) % 5), 2))
		for cy in range(-alt + 1, 9):
			l.set_cell(Vector2i(cx, cy), 0, Vector2i(6, 3))
	for p in plataformas:   # [c0, c1, fila]
		for cx in range(p[0], p[1] + 1):
			var k := 4 if cx == p[0] else (6 if cx == p[1] else 5)
			l.set_cell(Vector2i(cx, p[2]), 1, Vector2i(k, 0))
	return l

func limites_camara(padre: Node, ts: String) -> void:
	var l := nodo(padre, "TileMapLayer", "LimitesCamara") as TileMapLayer
	l.tile_set = load(ARTE + "tilesets/" + ts) as TileSet
	l.add_to_group("tilemap", true)
	l.collision_enabled = false
	l.visible = false
	l.set_cell(Vector2i(0, -16), 1, Vector2i(4, 0))
	l.set_cell(Vector2i(COLS - 1, -16), 1, Vector2i(4, 0))

func vespera(pos: Vector2) -> void:
	var p := raiz.get_node("Personaje")
	var v := (load(VESPERA) as PackedScene).instantiate() as Node2D
	add(p, v, "Vespera")
	v.position = pos

func muros_y_spawn(h: Array, x_fin: float) -> void:
	var tr := raiz.get_node("transaccion")
	var sp := nodo(tr, "Marker2D", "SpawnPoint", Vector2(60, -2))
	sp.set_script(load("res://sistemas/scene_transition/spawn_point.gd"))
	sp.set("door_id", "inicio")
	caja_estatica(tr, "MuroIzquierdo", Vector2(-8, -150), Vector2(16, 600))
	caja_estatica(tr, "MuroDerecho", Vector2(COLS * 16 + 8, -150), Vector2(16, 600))

func puerta(destino: String, x: float, y: float) -> void:
	var tr := raiz.get_node("transaccion")
	var d := area_caja(tr, "Salida", Vector2(x, y - 30), Vector2(40, 120), "res://sistemas/scene_transition/door.gd")
	d.set("next_scene_path", destino)
	d.set("destination_door_id", "inicio")
	var b := caja_estatica(tr, "BloqueoSalida", Vector2(x - 50, y - 100), Vector2(10, 260))
	b.set("collision_layer", 1)

func director(script: String, habs: Array[String], zoom: float) -> Node:
	var d := nodo(raiz, "Node", "Director")
	d.set_script(load(script))
	d.set("habilidades_iniciales", habs)
	d.set("zoom_camara", zoom)
	return d

func escenas(nombres: Array) -> Array[PackedScene]:
	var a: Array[PackedScene] = []
	for n in nombres:
		a.append(load("res://capitulos/cap1/enemigos/%s.tscn" % n) as PackedScene)
	return a

func unico(n: Node) -> void:
	n.unique_name_in_owner = true

func hongos(padre: Node, h: Array, x0: float, x1: float, n: int, sufijo := "") -> void:
	for i in n:
		var x := rng.randf_range(x0, x1)
		inst(padre, ARTE + "props/hongo_luminoso.tscn", "Hongo%s%d" % [sufijo, i], Vector2(x, superficie(h, x) + 1), rng.randf_range(0.7, 1.3), 1)

func matorrales(padre: Node, h: Array, carpeta: String, x0: float, x1: float, n: int, sufijo := "") -> void:
	var lista := ["arbusto", "roca", "hongo_a", "planta", "enredadera", "rama_seca", "raices"]
	var mult := {"arbusto": 0.28, "roca": 0.7, "hongo_a": 0.9, "planta": 0.7, "enredadera": 0.9, "rama_seca": 0.5, "raices": 0.5}
	for i in n:
		var t: String = lista[rng.randi() % lista.size()]
		var x := rng.randf_range(x0, x1)
		spr(padre, "%s%s%d" % [t.capitalize().replace(" ", ""), sufijo, i], EXT + carpeta + "/" + t + ".png", Vector2(x, superficie(h, x) + 2), mult[t], 1, rng.randf() < 0.5)

# ------------------------------------------------------------------ E2
func gen_e2() -> void:
	var r := nuevo_nivel("C1E2Sendero")
	var h := alturas([[47, 57, 1], [58, 67, 2], [68, 72, 1], [128, 140, 1], [100, 103, 1]])
	var plataformas := [[88, 94, -4], [114, 119, -3]]
	var tm := raiz.get_node("tilemaplayers")
	capa_suelo(tm, "Suelo", "ts_bosque.tres", h, plataformas)
	limites_camara(tm, "ts_bosque.tres")
	var sp := raiz.get_node("sprites")
	var fondo := inst(sp, ARTE + "fondos/parallax_bosque.tscn", "Fondo", Vector2.ZERO, 1.0, -10)
	var deco := nodo(sp, "Node2D", "Decoracion") as Node2D
	for i in [[150, 1.2], [520, 1.0], [880, 1.35], [1300, 1.15], [1760, 1.3], [2150, 1.1], [2430, 1.25]]:
		var x: float = i[0]
		inst(deco, ARTE + "props/arbol_gigante.tscn", "ArbolGigante%d" % int(x), Vector2(x, superficie(h, x) + 4), i[1], -2).modulate = Color(0.85, 0.9, 0.95)
	hongos(deco, h, 20, 2540, 26)
	matorrales(deco, h, "bosque", 20, 2540, 34)
	var tronco := nodo(deco, "Node2D", "TroncoCaido", Vector2(660, 0)) as Node2D
	unico(tronco)
	spr(tronco, "Sprite", EXT + "bosque/rama_seca.png", Vector2(0, 3), 1.0, 1)
	var tc := caja_estatica(tronco, "Colision", Vector2(0, -11), Vector2(104, 22))
	tc.set("collision_layer", 1)
	spr(deco, "CartelSendero", EXT + "bosque/cartel.png", Vector2(130, 0), 1.0, 1)
	var arb := spr(deco, "ArbustoCriatura", EXT + "bosque/arbusto.png", Vector2(470, 2), 0.32, 6)
	arb.modulate = Color(0.9, 1, 0.95)
	unico(arb)
	# marcadores de guion
	var guion := nodo(raiz, "Node2D", "Marcadores") as Node2D
	unico(marcador(guion, "PosRuidos", Vector2(300, -2)))
	unico(marcador(guion, "PosSaltoCriatura", Vector2(500, -10)))
	unico(marcador(guion, "PosCriaturaTutorial", Vector2(1260, -2)))
	# oleada
	var en := raiz.get_node("enemigos")
	var ol := nodo(en, "Node2D", "Oleada")
	ol.set_script(load("res://sistemas/capitulos/oleada_enemigos.gd"))
	ol.set("escenas", escenas(["criatura_salvaje"]))
	for i in 3:
		marcador(ol, "Spawn%d" % (i + 1), Vector2(1800 + i * 70, -4))
	unico(ol)
	# plantas
	var plantas := nodo(raiz, "Node2D", "Plantas") as Node2D
	unico(plantas)
	var pl := [["mandragora", 1464, -4 * 16], ["musgo_lunar", 2000, 0], ["mandragora", 2260, -16]]
	for i in pl.size():
		var p := (load("res://sistemas/recoleccion/ingrediente_pickup.tscn") as PackedScene).instantiate() as Node2D
		add(plantas, p, "Planta%d" % (i + 1))
		p.position = Vector2(pl[i][1], pl[i][2] - 22)
		p.set("id", pl[i][0])
	vespera(Vector2(60, -2))
	muros_y_spawn(h, 2560)
	puerta(ESC + "c1_e3_bosque_marchito.tscn", 2500, 0)
	unico(raiz.get_node("transaccion/Salida"))
	unico(raiz.get_node("transaccion/BloqueoSalida"))
	director(ESC + "director_e2_sendero.gd", ["ataque_basico", "dash"] as Array[String], 2.6)
	guardar(raiz, ESC + "c1_e2_sendero.tscn")

# ------------------------------------------------------------------ E3
func gen_e3() -> void:
	var r := nuevo_nivel("C1E3BosqueMarchito")
	var h := alturas([[50, 62, 1], [63, 72, 2], [73, 80, 1], [140, 150, 1], [105, 108, 1]])
	var plataformas := [[88, 95, -4], [118, 124, -3], [60, 66, -5]]
	var tm := raiz.get_node("tilemaplayers")
	capa_suelo(tm, "Suelo", "ts_bosque.tres", h, plataformas)
	var marc := capa_suelo(tm, "SueloMarchito", "ts_bosque_marchito.tres", h, plataformas, false)
	marc.collision_enabled = false
	var mat := ShaderMaterial.new()
	mat.shader = load(ESC + "e3_fundido_marchito.gdshader") as Shader
	mat.set_shader_parameter("x_ini", 450.0)
	mat.set_shader_parameter("x_fin", 1500.0)
	marc.material = mat
	limites_camara(tm, "ts_bosque.tres")
	var sp := raiz.get_node("sprites")
	var fondo := nodo(sp, "Node2D", "Fondo") as Node2D
	fondo.z_index = -10
	inst(fondo, ARTE + "fondos/parallax_bosque.tscn", "ParallaxBosque", Vector2.ZERO)
	var pm := inst(fondo, ARTE + "fondos/parallax_bosque_marchito.tscn", "ParallaxMarchito", Vector2.ZERO)
	pm.modulate.a = 0.0
	unico(pm)
	var cm := nodo(raiz, "CanvasModulate", "TintePaisaje") as CanvasModulate
	cm.color = Color(1, 1, 1)
	unico(cm)
	var deco := nodo(sp, "Node2D", "Decoracion") as Node2D
	# arboles: sanos a la izquierda, marchitos a la derecha
	for i in [[130, 1.2, false], [420, 1.0, false], [980, 1.3, true], [1330, 1.15, true], [1700, 1.3, true], [2000, 1.1, true], [2420, 1.25, true]]:
		var x: float = i[0]
		var ruta := ARTE + ("props/arbol_gigante_marchito.tscn" if i[2] else "props/arbol_gigante.tscn")
		inst(deco, ruta, "Arbol%d" % int(x), Vector2(x, superficie(h, x) + 4), i[1], -2).modulate = Color(0.85, 0.88, 0.95)
	hongos(deco, h, 20, 700, 12)
	hongos(deco, h, 700, 1300, 4, "Tenue")
	matorrales(deco, h, "bosque", 20, 600, 12)
	matorrales(deco, h, "bosque_marchito", 600, 2540, 36, "M")
	for i in 6:   # raices con marcas plateadas a medida que avanza
		var x := 1250.0 + i * 190.0 + rng.randf_range(-40, 40)
		inst(deco, ARTE + "props/raiz_plateada.tscn", "RaizMarcada%d" % i, Vector2(x, superficie(h, x) + 2), rng.randf_range(0.5, 0.8), 1)
	# arbol interactuable
	var ax := 780.0
	var arbol := inst(deco, ARTE + "props/arbol_gigante_marchito.tscn", "ArbolEnergia", Vector2(ax, superficie(h, ax) + 4), 1.4, -1)
	var it := area_caja(arbol, "InteractuarArbol", Vector2(0, -34), Vector2(150, 70), "res://sistemas/interaccion/interactuable.gd")
	it.set("id", "arbol")
	it.set("dialogue_path", "res://sistemas/dialogue_system/dialogues/cap1/c1_e3_arbol.json")
	it.set("one_shot", true)
	it.set("offset_icono", Vector2(0, -90))
	it.scale = Vector2(1.0 / 1.4, 1.0 / 1.4)
	unico(it)
	# oleadas
	var en := raiz.get_node("enemigos")
	var o1 := nodo(en, "Node2D", "Oleada1")
	o1.set_script(load("res://sistemas/capitulos/oleada_enemigos.gd"))
	o1.set("escenas", escenas(["criatura_corrupta"]))
	for i in 3:
		marcador(o1, "Spawn%d" % (i + 1), Vector2(1100 + i * 70, -4))
	unico(o1)
	var o2 := nodo(en, "Node2D", "Oleada2")
	o2.set_script(load("res://sistemas/capitulos/oleada_enemigos.gd"))
	o2.set("escenas", escenas(["criatura_corrupta", "criatura_corrupta", "imp_corrupto"]))
	marcador(o2, "Spawn1", Vector2(1650, -4))
	marcador(o2, "Spawn2", Vector2(1720, -4))
	marcador(o2, "Spawn3", Vector2(1800, -60))
	unico(o2)
	# raiz plateada interactuable
	var rx := 2200.0
	var rp := inst(deco, ARTE + "props/raiz_plateada.tscn", "RaizEnergia", Vector2(rx, superficie(h, rx) + 2), 1.0, 1)
	var it2 := area_caja(rp, "InteractuarRaiz", Vector2(0, -14), Vector2(60, 40), "res://sistemas/interaccion/interactuable.gd")
	it2.set("id", "raiz")
	it2.set("offset_icono", Vector2(0, -60))
	unico(it2)
	unico(rp)
	var bloq := caja_estatica(raiz.get_node("transaccion"), "BloqueoArbol", Vector2(1000, -100), Vector2(10, 260))
	unico(bloq)
	vespera(Vector2(60, -2))
	muros_y_spawn(h, 2560)
	puerta(ESC + "c1_e4_lumenar.tscn", 2500, 0)
	unico(raiz.get_node("transaccion/Salida"))
	unico(raiz.get_node("transaccion/BloqueoSalida"))
	director(ESC + "director_e3_bosque.gd", ["ataque_basico", "dash", "habilidad_1"] as Array[String], 2.6)
	guardar(raiz, ESC + "c1_e3_bosque_marchito.tscn")
