extends Node
## Captura de la pantalla de entrada (logo). godot --path . res://capitulos/cap1/pruebas/captura_entrada.tscn --resolution 1600x720 -- salida.png
var _ejecutor := false

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	get_tree().root.add_child.call_deferred(e)

func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var escena: Control = (load("res://ui/inicio_juego/entrar_al_juego/entrada.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(escena)
	await get_tree().create_timer(3.3).timeout
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
