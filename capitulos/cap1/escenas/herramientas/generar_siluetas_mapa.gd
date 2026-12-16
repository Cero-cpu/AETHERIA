extends SceneTree
## Genera la silueta de cada sala para la pantalla de mapa: un PNG por sala en res://capitulos/cap1/mapa/siluetas/,
## 1 píxel = 1 celda de 8 px de mundo, cubriendo el rect de la sala de mapa_cap1.json.
##   blanco opaco  = borde del terreno (celda sólida junto a aire): la "tinta" del mapa
##   blanco α 0.28 = espacio recorrible (aire dentro del rect)
##   transparente  = roca maciza
## El color final lo pone el mapa al dibujar (tinte por zona).
##   godot --headless --path /home/cachy/aetheria -s res://capitulos/cap1/escenas/herramientas/generar_siluetas_mapa.gd
## Ejecutar después de generar_mapa.gd (usa sus rects).

const DATOS := preload("res://capitulos/cap1/mundo_cap1.gd")
const CELDA := 8.0
const CARPETA := "res://capitulos/cap1/mapa/siluetas/"
const ALFA_AIRE := 0.28

func _init() -> void:
	process_frame.connect(_generar, CONNECT_ONE_SHOT)

func _generar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	var salas_js: Dictionary = DatosMapa.salas()
	for sid in DATOS.SALAS:
		if not salas_js.has(sid):
			continue
		var raiz: Node = (load(DATOS.SALAS[sid].ruta) as PackedScene).instantiate()
		var rect := DatosMapa.rect_de(sid)
		var w := int(ceilf(rect.size.x / CELDA))
		var h := int(ceilf(rect.size.y / CELDA))
		var solido := PackedByteArray()
		solido.resize(w * h)
		for n in raiz.find_children("*", "TileMapLayer", true, false):
			var capa := n as TileMapLayer
			if capa.tile_set == null or capa.tile_set.get_physics_layers_count() == 0 or not capa.collision_enabled:
				continue
			if capa.name == "LimitesCamara":
				continue
			var ts := Vector2(capa.tile_set.tile_size)
			var xf := RectSala._a_raiz(capa, raiz)
			for c in capa.get_used_cells():
				var td := capa.get_cell_tile_data(c)
				if td == null or td.get_collision_polygons_count(0) == 0:
					continue
				var a := xf * (Vector2(c) * ts)
				var b := xf * (Vector2(c + Vector2i.ONE) * ts)
				var x0 := int(floorf((minf(a.x, b.x) - rect.position.x) / CELDA))
				var x1 := int(ceilf((maxf(a.x, b.x) - rect.position.x) / CELDA))
				var y0 := int(floorf((minf(a.y, b.y) - rect.position.y) / CELDA))
				var y1 := int(ceilf((maxf(a.y, b.y) - rect.position.y) / CELDA))
				for y in range(maxi(y0, 0), mini(y1, h)):
					for x in range(maxi(x0, 0), mini(x1, w)):
						solido[y * w + x] = 1
		raiz.free()
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				if solido[y * w + x] == 0:
					img.set_pixel(x, y, Color(1, 1, 1, ALFA_AIRE))
					continue
				var borde := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and solido[q.y * w + q.x] == 0:
						borde = true
						break
				if borde:
					img.set_pixel(x, y, Color.WHITE)
		img.save_png(ProjectSettings.globalize_path(CARPETA + sid + ".png"))
		print("silueta ", sid, " ", w, "x", h)
	quit(0)
