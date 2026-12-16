extends Node
## Mide la física real: salto completo, salto corto, doble salto, salto en carrera y dash.
var _sala: Node

func _tecla(a: String, p: bool) -> void:
	if p: Input.action_press(a)
	else: Input.action_release(a)

func _ready() -> void:
	_sala = load("res://capitulos/cap1/pruebas/sala_pruebas.tscn").instantiate()
	add_child(_sala)
	_correr.call_deferred()

func _esperar_suelo(j: CharacterBody2D) -> void:
	await get_tree().create_timer(0.3).timeout
	while not j.is_on_floor():
		await get_tree().physics_frame

func _medir(j: CharacterBody2D, nombre: String, hold: float, dir: float, doble_a: float = -1.0) -> void:
	await _esperar_suelo(j)
	await get_tree().create_timer(0.4).timeout
	var y0 := j.global_position.y; var x0 := j.global_position.x
	var ymin := y0; var t := 0.0; var t_pico := 0.0
	if dir != 0.0: _tecla("ui_right" if dir > 0 else "ui_left", true)
	if dir != 0.0: await get_tree().create_timer(0.5).timeout
	x0 = j.global_position.x
	_tecla("ui_accept", true)
	var dobl := false
	var tiempo := 0.0
	while true:
		await get_tree().physics_frame
		tiempo += get_physics_process_delta_time()
		if tiempo >= hold: _tecla("ui_accept", false)
		if doble_a >= 0.0 and not dobl and tiempo >= doble_a:
			dobl = true; _tecla("ui_accept", false); await get_tree().physics_frame; _tecla("ui_accept", true)
		if dobl and tiempo >= doble_a + 0.4: _tecla("ui_accept", false)
		if j.global_position.y < ymin:
			ymin = j.global_position.y; t_pico = tiempo
		if tiempo > 0.1 and j.is_on_floor(): break
		if tiempo > 3.0: break
	_tecla("ui_accept", false); _tecla("ui_right", false); _tecla("ui_left", false)
	print("%s: altura=%.1f  t_pico=%.3f  t_aire=%.3f  dist_x=%.1f" % [nombre, y0 - ymin, t_pico, tiempo, absf(j.global_position.x - x0)])

func _correr() -> void:
	var j: CharacterBody2D = _sala.get_node("Personaje/Vespera")
	print("physics fps=", Engine.physics_ticks_per_second, " cfg: h=", j.jump_height, " tp=", j.jump_time_to_peak, " td=", j.jump_time_to_descent)
	await _medir(j, "salto completo parado", 0.6, 0.0)
	await _medir(j, "salto corto (toque 0.05s)", 0.05, 0.0)
	await _medir(j, "salto corto (toque 0.10s)", 0.10, 0.0)
	await _medir(j, "salto completo corriendo", 0.6, 1.0)
	await _medir(j, "doble salto (2º a 0.30s)", 0.6, 0.0, 0.30)
	get_tree().quit(0)
