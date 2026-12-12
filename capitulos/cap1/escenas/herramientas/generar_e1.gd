extends Node
## Genera res://capitulos/cap1/escenas/c1_e1_cabana.tscn (blockout + arte). Tras generarla, la .tscn es la fuente de verdad.
## godot --headless --path /home/cachy/aetheria res://capitulos/cap1/escenas/herramientas/generar_e1.tscn
## Escribe c1_e1_cabana_plano.tscn (plano); luego convertir_e1.py lo vuelve heredado de Nivel_Base.
const E := "res://assets_externos/cap1/"
const A := "res://capitulos/cap1/arte/"
const K := 1.0 / 3.0
const BASE := "res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn"
const VESPERA := "res://personajes_scenes/POR REINOS/Lumenar/vespera/vespera.tscn"
const DLG := "res://sistemas/dialogue_system/dialogues/cap1/"
const IZQ := -48.0     # x del muro izquierdo
const DER := 480.0     # x del muro derecho

var raiz: Node

func _ready() -> void:
	var base := load(BASE) as PackedScene
	raiz = base.instantiate(PackedScene.GEN_EDIT_STATE_MAIN_INHERITED)
	raiz.name = "C1E1Cabana"
	raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# --- Jugadora y spawn
	var vesp := (load(VESPERA) as PackedScene).instantiate()
	vesp.name = "Vespera"
	vesp.position = Vector2(70, -2)
	n(raiz.get_node("Personaje"), vesp)
	var sp := Marker2D.new(); sp.name = "SpawnPoint"
	sp.set_script(load("res://sistemas/scene_transition/spawn_point.gd"))
	sp.set("door_id", "inicio")
	sp.position = Vector2(70, -2)
	n(raiz, sp)

	# --- Suelo y techo (la camara toma limites de aqui)
	var ts := load(A + "tilesets/ts_cabana.tres") as TileSet
	var suelo := TileMapLayer.new(); suelo.name = "Suelo"; suelo.tile_set = ts
	suelo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	suelo.add_to_group("tilemap", true)
	var techo := TileMapLayer.new(); techo.name = "Techo"; techo.tile_set = ts
	techo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	techo.add_to_group("tilemap", true)
	techo.z_index = -3
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for x in range(int(IZQ / 16.0), int(DER / 16.0)):
		suelo.set_cell(Vector2i(x, 0), 0, Vector2i(rng.randi() % 2, 0))
		for y in range(1, 7):
			suelo.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi() % 2, 1))
		techo.set_cell(Vector2i(x, -12), 0, Vector2i(rng.randi() % 2, 1))
	n(raiz.get_node("tilemaplayers"), suelo)
	n(raiz.get_node("tilemaplayers"), techo)

	# --- Muros invisibles
	var paredes := Node2D.new(); paredes.name = "Paredes"; n(raiz, paredes)
	muro(paredes, "MuroIzq", IZQ - 4.0)
	muro(paredes, "MuroDer", DER + 4.0)

	# --- Arte
	var sprites: Node = raiz.get_node("sprites")
	var fondo := (load(A + "fondos/fondo_cabana.tscn") as PackedScene).instantiate()
	fondo.name = "FondoCabana"; fondo.z_index = -5
	n(sprites, fondo)

	var troncos := Node2D.new(); troncos.name = "Troncos"; troncos.z_index = -2; n(sprites, troncos)
	var corteza := load(E + "bosque/tileset_tronco_gigante.png") as Texture2D
	for lado in [0, 1]:
		var x0: float = IZQ if lado == 0 else DER - 48.0
		for i in 4:
			var s := Sprite2D.new(); s.name = "Corteza%s%d" % ["Izq" if lado == 0 else "Der", i]
			s.texture = corteza; s.centered = false
			s.region_enabled = true
			s.region_rect = Rect2(722 if lado == 0 else 866, [96, 288, 480, 288][i], 142, 142)
			s.scale = Vector2(K, K)
			s.position = Vector2(x0, -176 + i * 47.4)
			n(troncos, s)
	# raices (arbol antiguo) en las esquinas y bajo la mesa
	spr(troncos, "RaizIzq", E + "bosque/raices.png", Vector2(14, 1), K)
	var rd := spr(troncos, "RaizDer", E + "bosque/raices.png", Vector2(466, 1), K)
	rd.flip_h = true
	spr(troncos, "RaizTecho1", E + "bosque/raices.png", Vector2(70, -128), K).flip_v = true
	spr(troncos, "RaizTecho2", E + "bosque/raices.png", Vector2(300, -128), K).flip_v = true

	var props := Node2D.new(); props.name = "Props"; n(sprites, props)
	var luces := Node2D.new(); luces.name = "Luces"; luces.z_index = 3; n(sprites, luces)
	var ventanas := Node2D.new(); ventanas.name = "Ventanas"; ventanas.z_index = -4; n(sprites, ventanas)
	for vx in [200.0, 345.0]:
		var v := spr(ventanas, "Ventana%d" % int(vx), E + "cabana/ventana.png", Vector2(vx, -36), K)
		halo_luz(luces, "HaloVentana%d" % int(vx), "halo_dorado_128", Vector2(vx, -68), 0.8, 0.4)
	pr(props, "EstanteriaFrascos1", "estanteria_frascos", 40)
	pr(props, "EstanteriaFrascos2", "estanteria_frascos", 118)
	pr(props, "Caldero", "caldero", 205)
	pr(props, "Mesa", "mesa", 275)
	pr(props, "Silla", "silla", 322)
	pr(props, "Barril", "barril", 372)
	pr(props, "Cajas", "cajas", 406)
	var sobre := Node2D.new(); sobre.name = "SobreMesa"; sobre.z_index = 1; n(props, sobre)
	spr(sobre, "Pergamino", E + "cabana/pergamino.png", Vector2(266, -20), K)
	spr(sobre, "Libro", E + "cabana/libro.png", Vector2(284, -20), K)
	spr(sobre, "Taza", E + "cabana/taza.png", Vector2(294, -20), K)
	spr(sobre, "Tintero", E + "cabana/tintero.png", Vector2(256, -20), K)
	spr(props, "JarronFlores", E + "cabana/jarron_flores.png", Vector2(372, -30), K).z_index = 1
	spr(props, "Frascos", E + "cabana/frascos.png", Vector2(413, -34), K).z_index = 1
	spr(props, "Puerta", E + "cabana/puerta.png", Vector2(452, 0), K).z_index = -1
	# velas con halo
	for p in [["VelaSuelo", 14.0, 0.0], ["VelaMesa", 265.0, -21.0], ["VelaCaldero", 233.0, 0.0]]:
		var vela := spr(props, p[0], E + "cabana/vela.png", Vector2(p[1], p[2]), K)
		vela.z_index = 1
		halo_luz(luces, "Halo" + p[0], "halo_dorado_64", Vector2(p[1], p[2] - 28), 0.5, 0.6)
	# plantas colgantes
	var cols := Node2D.new(); cols.name = "PlantasColgantes"; cols.z_index = 2; n(sprites, cols)
	var xs := [8.0, 100.0, 175.0, 240.0, 330.0, 400.0, 462.0]
	for i in xs.size():
		var tex := "enredadera" if i % 2 == 0 else "planta"
		var s := spr(cols, "Colgante%d" % (i + 1), E + "bosque/%s.png" % tex, Vector2(xs[i], -150 if tex == "enredadera" else -140), K)
		s.offset = Vector2(-s.texture.get_width() / 2.0, 0.0)
		if i % 3 == 1: s.flip_h = true

	# --- Interactuables
	var inter := Node2D.new(); inter.name = "Interactuables"; n(raiz, inter)
	interactuable(inter, "Frasco1", "frasco1", 40.0, DLG + "c1_e1_frasco1.json", 42)
	interactuable(inter, "Frasco2", "frasco2", 118.0, DLG + "c1_e1_frasco2.json", 42)
	interactuable(inter, "Recipiente", "recipiente", 205.0, DLG + "c1_e1_recipiente.json", 30)
	interactuable(inter, "Lista", "lista", 272.0, DLG + "c1_e1_lista.json", 26)
	interactuable(inter, "SillaInteractuable", "silla", 322.0, DLG + "c1_e1_silla.json", 22)
	var asiento := Marker2D.new(); asiento.name = "Asiento"; asiento.position = Vector2(324, -2)
	n(raiz.get_node("Interactuables/SillaInteractuable"), asiento)

	# --- Salida
	var salida := Node2D.new(); salida.name = "Salida"; n(raiz, salida)
	var puerta := area("PuertaSalida", Vector2(452, -32), Vector2(30, 64))
	n(salida, puerta); fija_shape(puerta)
	puerta.monitoring = false
	var aviso := area("AvisoPuerta", Vector2(412, -30), Vector2(26, 60))
	n(salida, aviso); fija_shape(aviso)
	var bloqueo := StaticBody2D.new(); bloqueo.name = "BloqueoSalida"; bloqueo.position = Vector2(428, -30)
	var cs := CollisionShape2D.new(); cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new(); sh.size = Vector2(4, 60); cs.shape = sh
	n(salida, bloqueo); n(bloqueo, cs)
	var dest := Marker2D.new(); dest.name = "RetrocesoPuerta"; dest.position = Vector2(370, -2); n(salida, dest)

	# --- Ambiente: tinte calido de interior
	var cm := CanvasModulate.new(); cm.name = "TinteInterior"; cm.color = Color(0.88, 0.8, 0.95)
	n(raiz, cm)

	# --- Fundido a negro inicial (el director lo anima)
	var capa := CanvasLayer.new(); capa.name = "CapaNegro"; capa.layer = 5; n(raiz, capa)
	var neg := ColorRect.new(); neg.name = "Negro"; neg.color = Color.BLACK
	neg.set_anchors_preset(Control.PRESET_FULL_RECT); neg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n(capa, neg)

	# --- Director
	var dir := Node.new(); dir.name = "Director"
	dir.set_script(load("res://capitulos/cap1/escenas/director_e1_cabana.gd"))
	dir.set("habilidades_iniciales", ["__ninguna"] as Array[String])
	dir.set("zoom_camara", 3.2)
	n(raiz, dir)

	var ps := PackedScene.new()
	print("pack: ", ps.pack(raiz))
	print("save: ", ResourceSaver.save(ps, "res://capitulos/cap1/escenas/herramientas/c1_e1_cabana_plano.tscn"))
	get_tree().quit()

# ---------------------------------------------------------------- utilidades
func n(padre: Node, hijo: Node) -> Node:
	padre.add_child(hijo)
	hijo.owner = raiz
	return hijo

func spr(padre: Node, nombre: String, ruta: String, pos: Vector2, escala: float) -> Sprite2D:
	var s := Sprite2D.new(); s.name = nombre
	s.texture = load(ruta); s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.scale = Vector2(escala, escala); s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n(padre, s)
	return s

func pr(padre: Node, nombre: String, escena: String, x: float) -> Node:
	var p := (load(A + "props/%s.tscn" % escena) as PackedScene).instantiate()
	p.name = nombre; p.position = Vector2(x, 0)
	n(padre, p)
	return p

func halo_luz(padre: Node, nombre: String, tex: String, pos: Vector2, escala: float, alfa: float) -> Sprite2D:
	var h := Sprite2D.new(); h.name = nombre
	h.texture = load(E + "efectos/%s.png" % tex)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	h.material = m
	h.modulate = Color(1, 1, 1, alfa)
	h.position = pos
	h.scale = Vector2(escala, escala)
	h.set_script(load(A + "props/luz_pulso.gd"))
	n(padre, h)
	return h

func area(nombre: String, pos: Vector2, tam: Vector2) -> Area2D:
	var a := Area2D.new(); a.name = nombre; a.position = pos
	a.collision_layer = 0; a.collision_mask = 0xFFFFFFFF
	a.set_meta("tam", tam)
	return a

func fija_shape(a: Area2D) -> void:
	var cs := CollisionShape2D.new(); cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new(); sh.size = a.get_meta("tam"); cs.shape = sh
	a.remove_meta("tam")
	n(a, cs)

func interactuable(padre: Node, nombre: String, id: String, x: float, dlg: String, ancho: float) -> Area2D:
	var a := Area2D.new(); a.name = nombre
	a.set_script(load("res://sistemas/interaccion/interactuable.gd"))
	a.position = Vector2(x, 0)
	a.collision_layer = 0; a.collision_mask = 2
	a.set("id", id); a.set("dialogue_path", dlg)
	a.set("offset_icono", Vector2(0, -62))
	n(padre, a)
	var cs := CollisionShape2D.new(); cs.name = "CollisionShape2D"; cs.position = Vector2(0, -20)
	var sh := RectangleShape2D.new(); sh.size = Vector2(ancho, 40); cs.shape = sh
	n(a, cs)
	return a

func muro(padre: Node, nombre: String, x: float) -> void:
	var b := StaticBody2D.new(); b.name = nombre; b.position = Vector2(x, -100)
	var cs := CollisionShape2D.new(); cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new(); sh.size = Vector2(8, 400); cs.shape = sh
	n(padre, b); n(b, cs)
