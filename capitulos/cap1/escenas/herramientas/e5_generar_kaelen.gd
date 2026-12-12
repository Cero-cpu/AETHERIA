extends SceneTree
## Genera npcs/kaelen_silueta.tscn (silueta de Kaelen con Polygon2D).
## godot --headless --path . -s res://capitulos/cap1/escenas/herramientas/e5_generar_kaelen.gd
## Despues de generar, la .tscn es la fuente de verdad.

const FILL := Color(0.11, 0.09, 0.25)
const LINEA := Color(0.72, 0.64, 0.96)

func _init() -> void:
	var raiz := Node2D.new()
	raiz.name = "KaelenSilueta"
	raiz.set_script(load("res://capitulos/cap1/npcs/kaelen_silueta.gd"))
	raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cuerpo := Node2D.new()
	cuerpo.name = "Cuerpo"
	raiz.add_child(cuerpo)
	cuerpo.owner = raiz
	# Mira hacia la IZQUIERDA (hacia Vespera). Origen = pies. Altura ~49 px.
	var formas := {
		"BrazoTrasero": [[10, -40], [15, -38], [14, -26], [9, -27]],
		"PiernaTrasera": [[1, 0], [8, 0], [8, -20], [0, -20]],
		"PiernaDelantera": [[-7, 0], [-1, 0], [0, -20], [-8, -20]],
		"Coleta": [[3, -49], [11, -46], [10, -39], [5, -43]],
		"Torso": [[-8, -20], [8, -20], [10, -30], [13, -42], [-13, -42], [-10, -30]],
		"HombreraTrasera": [[15, -41], [9, -46], [5, -43], [6, -35], [14, -35]],
		"HombreraDelantera": [[-15, -41], [-9, -46], [-5, -43], [-6, -35], [-14, -35]],
		"Cabeza": [[-3, -52], [3, -52], [5, -48], [5, -45], [2, -43], [-2, -43], [-5, -45], [-5, -48]],
		"BrazoDelantero": [[-16, -40], [-10, -40], [-11, -30], [-17, -30]],
		"Antebrazo": [[-18, -33], [-11, -30], [-14, -22], [-21, -24]],
		"Puno": [[-25, -26], [-14, -26], [-13, -16], [-25, -15]],
	}
	for n in formas:
		var pts := PackedVector2Array()
		for p in formas[n]:
			pts.append(Vector2(p[0], p[1]))
		var poly := Polygon2D.new()
		poly.name = n
		poly.polygon = pts
		poly.color = FILL
		cuerpo.add_child(poly)
		poly.owner = raiz
		var ln := Line2D.new()
		ln.name = "Contorno"
		ln.points = pts
		ln.closed = true
		ln.width = 0.9
		ln.default_color = LINEA
		poly.add_child(ln)
		ln.owner = raiz
	# circuitos magicos en el torso
	for i in 3:
		var c := Line2D.new()
		c.name = "Circuito%d" % (i + 1)
		c.width = 0.6
		c.default_color = Color(0.6, 0.55, 0.95, 0.8)
		c.points = PackedVector2Array([Vector2(-6 + i * 5, -22), Vector2(-6 + i * 5, -30), Vector2(-3 + i * 5, -33), Vector2(-3 + i * 5, -40)])
		cuerpo.add_child(c)
		c.owner = raiz
	# marcador del puño + halo plateado + luz
	var puno := Marker2D.new()
	puno.name = "Puno"
	puno.position = Vector2(-19, -21)
	raiz.add_child(puno)
	puno.owner = raiz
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
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var halo := Sprite2D.new()
	halo.name = "Halo"
	halo.texture = tex
	halo.material = mat
	halo.modulate = Color(0.8, 0.86, 1.0, 0.8)
	halo.scale = Vector2(0.28, 0.28)
	puno.add_child(halo)
	halo.owner = raiz
	var luz := PointLight2D.new()
	luz.name = "Luz"
	luz.texture = tex
	luz.color = Color(0.82, 0.88, 1.0)
	luz.energy = 0.6
	luz.texture_scale = 0.5
	puno.add_child(luz)
	luz.owner = raiz
	var ps := PackedScene.new()
	ps.pack(raiz)
	var err := ResourceSaver.save(ps, "res://capitulos/cap1/npcs/kaelen_silueta.tscn")
	print("kaelen_silueta guardada: ", err)
	quit()
