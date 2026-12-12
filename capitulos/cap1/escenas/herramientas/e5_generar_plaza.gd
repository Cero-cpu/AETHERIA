extends SceneTree
## Genera escenas/c1_e5_plaza.tscn (hereda Nivel_Base). Despues de generar, la .tscn es la fuente de verdad.
## godot --headless --path . -s res://capitulos/cap1/escenas/herramientas/e5_generar_plaza.gd

const BASE := "res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn"
const P := "res://capitulos/cap1/arte/props/"
const SALIDA := "res://capitulos/cap1/escenas/c1_e5_plaza.tscn"
const X_MIN := -96
const X_MAX := 1952

var raiz: Node

func _init() -> void:
	raiz = (load(BASE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN_INHERITED)
	raiz.name = "C1E5Plaza"
	raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sprites := raiz.get_node("sprites")
	var tml := raiz.get_node("tilemaplayers")
	var npcs := raiz.get_node("NPCS")
	var enem := raiz.get_node("enemigos")
	var pers := raiz.get_node("Personaje")

	# --- fondo parallax
	add(sprites, inst("res://capitulos/cap1/arte/fondos/parallax_lumenar.tscn"), "Fondo")

	# --- suelo + terrazas
	var suelo := TileMapLayer.new()
	suelo.name = "Suelo"
	suelo.tile_set = load("res://capitulos/cap1/arte/tilesets/ts_lumenar.tres")
	suelo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	suelo.add_to_group("tilemap", true)
	add(tml, suelo)
	var celdas: Array[Vector2i] = []
	for x in range(X_MIN / 16, X_MAX / 16):
		for y in 12:
			celdas.append(Vector2i(x, y))
	suelo.set_cells_terrain_connect(celdas, 0, 0)
	# plataformas (one-way): [x_ini, x_fin, fila]  fila -2 = 32 px, -5 = 80 px
	for pl in [[600, 680, -2], [760, 840, -5], [940, 1020, -5], [1280, 1360, -2]]:
		var i := 0
		for x in range(pl[0] / 16, pl[1] / 16 + 1):
			suelo.set_cell(Vector2i(x, pl[2]), 0, Vector2i(8 + (i % 2), 4))
			i += 1

	# --- casas de fondo
	for c in [["casa_b", 60, 630, 732], ["casa_c", 400, 663, 549], ["casa_a", 760, 504, 549], ["casa_a", 1470, 504, 549], ["casa_b", 1720, 630, 732], ["casa_c", 1930, 663, 549]]:
		var s := Sprite2D.new()
		s.texture = load("res://assets_externos/cap1/lumenar/%s.png" % c[0])
		s.scale = Vector2.ONE / 3.0
		s.centered = false
		s.offset = Vector2(-c[2] / 2.0, -c[3])
		s.position = Vector2(c[1], 0)
		s.z_index = -2
		add(sprites, s, "Casa_%s_%d" % [c[0], c[1]])

	# --- props
	var props := Node2D.new()
	add(sprites, props, "Props")
	for x in [200, 430, 700, 1060, 1520, 1790]:
		add(props, inst(P + "farol.tscn"), "Farol_%d" % x, Vector2(x, 0), ["luces_ciudad"])
	for x in [330, 1220, 1660]:
		add(props, inst(P + "farol_alto.tscn"), "FarolAlto_%d" % x, Vector2(x, 0), ["luces_ciudad"])
	for x in [250, 520, 1580, 1830]:
		add(props, inst(P + "puesto_mercado.tscn"), "Puesto_%d" % x, Vector2(x, 0))
	for x in [900, 1340]:
		add(props, inst(P + "fuente.tscn"), "Fuente_%d" % x, Vector2(x, 0), ["fuentes"])
	for x in [290, 1560]:
		add(props, inst(P + "barril.tscn"), "Barril_%d" % x, Vector2(x, 0))
	for x in [310, 560, 1610]:
		add(props, inst(P + "cajas.tscn"), "Cajas_%d" % x, Vector2(x, 0))
	for x in [545, 1795]:
		add(props, inst(P + "ventana_dorada.tscn"), "Ventana_%d" % x, Vector2(x, -30), ["luces_ciudad"])
	var carreta := Sprite2D.new()
	carreta.texture = load("res://assets_externos/cap1/lumenar/carreta.png")
	carreta.scale = Vector2.ONE / 3.0
	carreta.centered = false
	carreta.offset = Vector2(-139, -225)
	carreta.position = Vector2(660, 0)
	add(props, carreta, "Carreta")
	var runas := Node2D.new()
	add(sprites, runas, "Runas")
	var i := 0
	for x in [150, 380, 640, 820, 1010, 1190, 1400, 1580, 1760]:
		add(runas, inst(P + "runa_flotante.tscn"), "Runa_%d" % i, Vector2(x, -70 - (i % 3) * 28))
		i += 1

	# --- barrera protectora
	var barrera := ColorRect.new()
	barrera.size = Vector2(2100, 250)
	barrera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barrera.z_index = 8
	var m := ShaderMaterial.new()
	m.shader = load("res://capitulos/cap1/escenas/e5_barrera.gdshader")
	m.set_shader_parameter("progreso", 0.0)
	barrera.material = m
	add(sprites, barrera, "Barrera", Vector2(-80, -250))
	barrera.unique_name_in_owner = true
	var chispas := CPUParticles2D.new()
	chispas.emitting = false
	chispas.one_shot = true
	chispas.amount = 140
	chispas.lifetime = 1.8
	chispas.explosiveness = 0.85
	chispas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	chispas.emission_rect_extents = Vector2(1000, 50)
	chispas.direction = Vector2(0, 1)
	chispas.spread = 40.0
	chispas.gravity = Vector2(0, 60)
	chispas.initial_velocity_min = 10.0
	chispas.initial_velocity_max = 50.0
	chispas.scale_amount_min = 1.5
	chispas.scale_amount_max = 3.0
	chispas.color = Color(0.85, 0.8, 1.0)
	chispas.z_index = 9
	add(sprites, chispas, "ChispasBarrera", Vector2(970, -200))
	chispas.unique_name_in_owner = true

	# --- spawn y jugador
	var sp := Marker2D.new()
	sp.set_script(load("res://sistemas/scene_transition/spawn_point.gd"))
	sp.set("door_id", "inicio")
	add(pers, sp, "SpawnPoint", Vector2(380, -2))
	var v := inst("res://personajes_scenes/POR REINOS/Lumenar/vespera/vespera.tscn")
	add(pers, v, "Vespera", Vector2(380, -2))

	# --- arena del jefe
	var arena := Node2D.new()
	add(raiz, arena, "Arena")
	var pj := Marker2D.new()
	add(arena, pj, "PosJefe", Vector2(1180, 0))
	pj.unique_name_in_owner = true
	var izq := Marker2D.new()
	add(arena, izq, "ArenaIzq", Vector2(480, 0))
	izq.unique_name_in_owner = true
	var der := Marker2D.new()
	add(arena, der, "ArenaDer", Vector2(1480, 0))
	der.unique_name_in_owner = true
	var pc := Node2D.new()
	add(arena, pc, "PuntosCorriente")
	pc.unique_name_in_owner = true
	# 2 altos (sobre las plataformas de 80 px) y 2 bajos
	for d in [["Alto1", 800, -92], ["Alto2", 980, -92], ["Bajo1", 560, -14], ["Bajo2", 1420, -14]]:
		add(pc, Marker2D.new(), d[0], Vector2(d[1], d[2]))
	# grieta de luz (se muestra tras los Despojados)
	var grieta := Node2D.new()
	add(arena, grieta, "Grieta", Vector2(1180, 0))
	grieta.unique_name_in_owner = true
	grieta.visible = false
	var cr := Polygon2D.new()
	cr.polygon = PackedVector2Array([Vector2(0, -78), Vector2(3, -52), Vector2(-3, -36), Vector2(2, -18), Vector2(-1, 0), Vector2(-3, -18), Vector2(2, -37), Vector2(-2, -54)])
	cr.color = Color(0.85, 0.9, 1.0)
	var madd := CanvasItemMaterial.new()
	madd.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cr.material = madd
	add(grieta, cr, "Fisura")
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	tex.gradient = g
	var halo := Sprite2D.new()
	halo.texture = tex
	halo.material = madd
	halo.modulate = Color(0.75, 0.82, 1.0, 0.7)
	halo.scale = Vector2(0.7, 1.1)
	add(grieta, halo, "Halo", Vector2(0, -38))

	# --- oleada de Despojados
	var ol := Node2D.new()
	ol.set_script(load("res://sistemas/capitulos/oleada_enemigos.gd"))
	var esc: Array[PackedScene] = [load("res://capitulos/cap1/enemigos/despojado.tscn")]
	ol.set("escenas", esc)
	add(enem, ol, "OleadaDespojados")
	ol.unique_name_in_owner = true
	for x in [640, 740, 850]:
		add(ol, Marker2D.new(), "Spawn_%d" % x, Vector2(x, -4))

	# --- civiles
	var civ := Node2D.new()
	add(npcs, civ, "Civiles")
	var com := inst("res://capitulos/cap1/npcs/comerciante.tscn")
	add(civ, com, "Comerciante", Vector2(450, 0))
	for c in [["aldeana", 500], ["aldeano_sombrero", 550], ["anciano", 590], ["aldeana", 1520], ["aldeano_sombrero", 1600], ["anciano", 1700], ["aldeana", 1760]]:
		var n := inst("res://capitulos/cap1/npcs/civil.tscn")
		n.set("tipo", c[0])
		n.set("mira_derecha", c[1] < 1000)
		add(civ, n, "%s_%d" % [c[0], c[1]], Vector2(c[1], 0))
	var hab := inst("res://capitulos/cap1/npcs/habitante.tscn")
	add(civ, hab, "Habitante", Vector2(1010, 0))
	hab.unique_name_in_owner = true

	# --- director
	# El script del director usa autoloads (no cargan con -s): se inyecta despues con e5_inyectar_director.py
	var dir := Node.new()
	add(raiz, dir, "Director")

	var ps := PackedScene.new()
	print("pack: ", ps.pack(raiz))
	print("save: ", ResourceSaver.save(ps, SALIDA))
	quit()

func inst(ruta: String) -> Node:
	return (load(ruta) as PackedScene).instantiate()

func add(padre: Node, n: Node, nombre := "", pos := Vector2.INF, grupos: Array = []) -> Node:
	if nombre != "":
		n.name = nombre
	padre.add_child(n)
	n.owner = raiz
	if pos != Vector2.INF and n is Node2D:
		(n as Node2D).position = pos
	elif pos != Vector2.INF and n is Control:
		(n as Control).position = pos
	for g in grupos:
		n.add_to_group(g, true)
	return n
