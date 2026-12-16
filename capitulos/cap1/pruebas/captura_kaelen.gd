extends Node2D
## Captura de Kaelen junto a Vespera (escala y pies en el suelo). Con ventana:
## godot --path . res://capitulos/cap1/pruebas/captura_kaelen.tscn -- <ruta.png>

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.08, 0.18))
	var v: Node2D = (load("res://personajes/reinos/lumenar/vespera/vespera.tscn") as PackedScene).instantiate()
	v.set_physics_process(false)
	v.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(v)
	v.position = Vector2(-30, -18)   # su origen está en el centro del cuerpo
	for c in v.get_children():
		if c is Camera2D:
			c.queue_free()
	var k: Node2D = (load("res://capitulos/cap1/npcs/kaelen_silueta.tscn") as PackedScene).instantiate()
	add_child(k)
	k.position = Vector2(30, 0)
	var suelo := Line2D.new()
	suelo.points = PackedVector2Array([Vector2(-80, 0), Vector2(80, 0)])
	suelo.width = 1
	add_child(suelo)
	var cam := Camera2D.new()
	cam.zoom = Vector2(6, 6)
	cam.position = Vector2(0, -30)
	add_child(cam)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
