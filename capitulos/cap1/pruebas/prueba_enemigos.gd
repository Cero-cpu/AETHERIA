extends Node2D

# Escena de prueba visual: los enemigos se quedan quietos (solo animación y shader).
# Con la variable de entorno CAPTURA=/ruta.png guarda una captura a ~1 s y sale.
func _ready() -> void:
	for h in get_children():
		if h is CharacterBody2D:
			h.set_physics_process(false)
	var ruta := OS.get_environment("CAPTURA")
	if ruta == "":
		return
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(ruta)
	get_tree().quit()
