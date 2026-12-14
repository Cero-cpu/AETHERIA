extends Node
## Prueba la sala blanca con controles reales: salto, dash y carrera. Con CAPTURA=ruta guarda una imagen.
var _sala: Node
var _ok := true

func _chk(c: bool, m: String) -> void:
	print(("OK: " if c else "FAIL: ") + m)
	if not c:
		_ok = false

func _tecla(accion: String, pulsar: bool) -> void:
	if pulsar:
		Input.action_press(accion)
	else:
		Input.action_release(accion)

func _ready() -> void:
	_sala = load("res://capitulos/cap1/pruebas/sala_pruebas.tscn").instantiate()
	add_child(_sala)
	_correr.call_deferred()

func _correr() -> void:
	var j: CharacterBody2D = _sala.get_node("Personaje/Vespera")
	await get_tree().create_timer(1.0).timeout
	_chk(j.is_on_floor(), "Vespera aterriza sobre el suelo blanco")
	# carrera
	_tecla("ui_right", true)
	await get_tree().create_timer(1.0).timeout
	_chk(absf(_sala._vel_max - j.max_speed) < 8.0, "velocidad máxima medida %.0f ≈ %.0f" % [_sala._vel_max, j.max_speed])
	_chk(_sala._t_acel_res > 0.0, "tiempo de aceleración medido (%.3f s)" % _sala._t_acel_res)
	# salto parado
	_tecla("ui_right", false)
	await get_tree().create_timer(0.5).timeout
	_tecla("ui_accept", true)
	await get_tree().create_timer(0.08).timeout
	_tecla("ui_accept", false)
	await get_tree().create_timer(1.2).timeout
	print("   salto: alt=%.1f t=%.3f dist=%.1f (config %.0f)" % [_sala._salto_alt, _sala._salto_tiempo, _sala._salto_dist, j.jump_height])
	_chk(_sala._salto_alt > 20.0, "se mide la altura del salto")
	# dash
	_tecla("dash", true)
	await get_tree().create_timer(0.06).timeout
	_tecla("dash", false)
	await get_tree().create_timer(0.8).timeout
	print("   dash: dist=%.1f dur=%.3f pico=%.0f" % [_sala._dash_dist, _sala._dash_dur, _sala._dash_vel])
	_chk(_sala._dash_dist > 10.0, "se mide el dash")
	var ruta := OS.get_environment("CAPTURA")
	if ruta != "":
		get_viewport().get_texture().get_image().save_png(ruta)
	print("RESULTADO: ", "OK" if _ok else "FALLOS")
	get_tree().quit(0 if _ok else 1)
