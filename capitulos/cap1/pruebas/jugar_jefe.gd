extends Node
## Abre la plaza real (e5) directo en la pelea del jefe, para jugarla a mano.
## godot --path . res://capitulos/cap1/pruebas/jugar_jefe.tscn
const E5 := "res://capitulos/cap1/escenas/c1_e5_plaza.tscn"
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
	Partida.ruta_guardado = "user://pruebas/partida_jefe.json"
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	var lista: Array[String] = ["ataque_basico", "dash", "habilidad_1"]
	EstadoJuego.set_habilidades(lista)
	EstadoJuego.flags["e5_despojados_hechos"] = true
	Mundo.visitadas["c1_e1_cabana"] = true
	SceneManager.change_scene(E5, "inicio")
