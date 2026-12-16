extends Node
## Guion simple para grabar un vídeo en la sala de pruebas (godot --write-movie). Sale solo al terminar.
var _sala: Node

func _p(a: String, v: bool) -> void:
	if v: Input.action_press(a)
	else: Input.action_release(a)

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _saltar(mantener: float) -> void:
	_p("ui_accept", true)
	await _esperar(mantener)
	_p("ui_accept", false)

func _ready() -> void:
	_sala = load("res://capitulos/cap1/pruebas/sala_pruebas.tscn").instantiate()
	add_child(_sala)
	_encuadre.call_deferred()
	_guion.call_deferred()

func _encuadre() -> void:
	var cam: Camera2D = _sala.get_node("Personaje/Vespera/Camera2D")
	cam.zoom = Vector2(3.2, 3.2)
	cam.limit_bottom = 90
	cam.position_smoothing_enabled = true
	_sala.get_node("Interfaz").visible = false

func _guion() -> void:
	await _esperar(1.2)
	# carrera hacia la derecha con salto completo
	_p("ui_right", true)
	await _esperar(0.7)
	await _saltar(0.5)
	await _esperar(0.5)
	# doble salto
	await _saltar(0.15)
	await _esperar(0.2)
	await _saltar(0.4)
	await _esperar(0.7)
	# dash
	_p("dash", true); await _esperar(0.05); _p("dash", false)
	await _esperar(0.9)
	# vuelta a la izquierda con saltos cortos
	_p("ui_right", false); _p("ui_left", true)
	await _esperar(0.5)
	for i in 3:
		await _saltar(0.07)
		await _esperar(0.45)
	# salto en carrera + dash aéreo
	await _saltar(0.5)
	await _esperar(0.25)
	_p("dash", true); await _esperar(0.05); _p("dash", false)
	await _esperar(0.8)
	_p("ui_left", false)
	await _esperar(1.0)
	get_tree().quit(0)
