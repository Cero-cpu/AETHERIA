extends Node2D
## Captura lado a lado de enemigos (goblin, criatura, despojado, imp) para revisar la infección.
## godot --path . res://capitulos/cap1/pruebas/captura_infeccion.tscn --resolution 1152x648 -- <salida.png> [zoom] [golpe]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var zoom := float(a[1]) if a.size() > 1 else 4.0
	var golpe := a.size() > 2 and a[2] == "golpe"
	var fondo := ColorRect.new()
	fondo.color = Color(0.16, 0.13, 0.22)
	fondo.position = Vector2(-1000, -600)
	fondo.size = Vector2(2000, 1200)
	add_child(fondo)
	var rutas := [
		"res://personajes/reinos/sylvaneth/enemigos/goblin/goblin.tscn",
		"res://capitulos/cap1/enemigos/criatura_corrupta.tscn",
		"res://capitulos/cap1/enemigos/despojado.tscn",
		"res://capitulos/cap1/enemigos/imp_corrupto.tscn",
	]
	var sep := 64.0
	var i := 0
	var nodos := []
	for r in rutas:
		var n: Node2D = load(r).instantiate()
		n.position = Vector2((i - 1.5) * sep, 25)
		add_child(n)
		nodos.append(n)
		i += 1
	var cam := Camera2D.new()
	cam.zoom = Vector2.ONE * zoom
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	for n in nodos:
		n.set_physics_process(false)
		n.set_process(true)
	await get_tree().create_timer(0.6).timeout
	if golpe:
		for n in nodos:
			var m = n.get("material_hit")
			if m is ShaderMaterial:
				m.set_shader_parameter("flash_fuerza", 1.0)
	await get_tree().create_timer(0.4).timeout
	var img := get_viewport().get_texture().get_image()
	print("captura ", a[0], " ", img.save_png(a[0]))
	get_tree().quit()
