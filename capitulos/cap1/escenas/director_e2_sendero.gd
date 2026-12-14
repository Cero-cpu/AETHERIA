extends DirectorEscena
## Escena 2: el sendero del bosque de Umbravia (tutorial de movimiento y combate).
## Nodos con nombre unico (%) en c1_e2_sendero.tscn: PosRuidos, PosSaltoCriatura, PosCriaturaTutorial, ArbustoCriatura,
## TroncoCaido (en Decoracion), Oleada, Plantas, Salida, BloqueoSalida.

const CRIATURA := preload("res://capitulos/cap1/enemigos/criatura_salvaje.tscn")
const D_RUIDOS := "res://sistemas/dialogue_system/dialogues/cap1/c1_e2_ruidos.json"
const D_FIN := "res://sistemas/dialogue_system/dialogues/cap1/c1_e2_fin.json"
const SIGUIENTE := "res://capitulos/cap1/escenas/c1_e3_bosque_marchito.tscn"

var _acciones: Array[String] = []
var paso := ""   ## etapa actual (depuracion y pruebas)
var _criatura_ruido: Node
var _criatura_tutorial: Node

func audio_escena() -> Dictionary:
	return {"musica": "sendero", "ambiente": ["bosque", "viento"]}

func secuencia() -> void:
	if jugador == null:
		return
	if completa():
		_modo_libre()
		return
	jugador.accion_ejecutada.connect(func(a: String): _acciones.append(a))
	%Salida.monitoring = false
	await esperar(0.6)
	objetivo("Sigue el sendero")
	# Ruidos entre los arbustos
	paso = "caminar"
	await caminar_hasta(%PosRuidos.global_position.x)
	paso = "ruidos"
	jugador.invulnerable = true
	await dialogo(D_RUIDOS)
	await _criatura_huye()
	jugador.invulnerable = false
	objetivo_ok()
	objetivo("Derrota a las criaturas que bloquean el sendero")
	# 1. Moverse
	paso = "moverse"
	var x0 := jugador.global_position.x
	Hud.mostrar_indicacion("Moverse: A / D o flechas", "Moverse: joystick izquierdo")
	while is_inside_tree() and absf(jugador.global_position.x - x0) < 150.0:
		await get_tree().process_frame
	# 2. Saltar el tronco
	paso = "saltar"
	_acciones.clear()
	Hud.mostrar_indicacion("Saltar: ESPACIO (doble salto en el aire) para superar el tronco", "Saltar: botón de salto para superar el tronco", "salto")
	await _esperar_accion("salto")
	while is_inside_tree() and jugador.global_position.x < %TroncoCaido.global_position.x + 70.0:
		await get_tree().process_frame
	# 3. Proyectil Arcano
	paso = "esperar_ataque_zona"
	while is_inside_tree() and jugador.global_position.x < 1000.0:
		await get_tree().process_frame
	_criatura_tutorial = _spawn_criatura(%PosCriaturaTutorial.global_position)
	paso = "atacar"
	_acciones.clear()
	Hud.mostrar_indicacion("Proyectil Arcano: J o clic izquierdo", "Proyectil Arcano: botón de ataque", "ataque_basico")
	await _esperar_accion("ataque_basico")
	# 4. Esquiva Etérea
	paso = "dash"
	_acciones.clear()
	Hud.mostrar_indicacion("Esquiva Etérea: K o SHIFT para evitar la embestida", "Esquiva Etérea: botón de esquiva", "dash")
	await _esperar_accion("dash")
	Hud.ocultar_indicacion()
	paso = "derrotar_criatura_tutorial"
	while is_inside_tree() and is_instance_valid(_criatura_tutorial):
		await get_tree().process_frame
	# Oleada de 3 criaturas
	paso = "avanzar_a_oleada"
	while is_inside_tree() and jugador.global_position.x < 1500.0:
		await get_tree().process_frame
	paso = "oleada"
	%Oleada.iniciar()
	await %Oleada.oleada_completada
	objetivo_ok()
	# Plantas
	paso = "plantas"
	objetivo("Recoge las 3 plantas")
	await _esperar_plantas()
	objetivo_ok()
	paso = "fin"
	await dialogo(D_FIN)
	# Salida
	objetivo("Continúa por el sendero hacia Lumenar")
	paso = "salida"
	%BloqueoSalida.queue_free()
	%Salida.monitoring = true
	completar()

## Sala ya completada: salida abierta, sin guion.
func _modo_libre() -> void:
	%BloqueoSalida.queue_free()
	%Salida.monitoring = true
	paso = "libre"

func _on_evento(id: String) -> void:
	if id == "e2_salta_criatura":
		_criatura_ruido = _spawn_criatura(%PosSaltoCriatura.global_position)
		if _criatura_ruido and "velocity" in _criatura_ruido:
			_criatura_ruido.velocity = Vector2(-300.0, -260.0)

func _spawn_criatura(pos: Vector2) -> Node:
	var c := CRIATURA.instantiate()
	get_parent().get_node("enemigos").add_child(c)
	c.global_position = pos
	OleadaEnemigos.sacar_del_suelo(c)
	return c

## La criatura echa a correr hacia el interior del bosque (lejos del jugador) y se pierde de vista
## cuando ya esta lejos; antes se desvanecia en el sitio a 0.5 s de terminar el dialogo.
func _criatura_huye() -> void:
	if is_instance_valid(_criatura_ruido):
		var c := _criatura_ruido as Node2D
		if c.has_method("huir"):
			c.huir(1.0, 260.0)
		var t := 0.0
		while is_instance_valid(c) and t < 3.0 and absf(c.global_position.x - jugador.global_position.x) < 700.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		if is_instance_valid(c):
			var tw := c.create_tween()
			tw.tween_property(c, "modulate:a", 0.0, 0.3)
			await tw.finished
			if is_instance_valid(c):
				c.queue_free()
	await esperar(0.3)

func _esperar_accion(accion: String) -> void:
	while is_inside_tree() and not _acciones.has(accion):
		await get_tree().process_frame

func _esperar_plantas() -> void:
	while is_inside_tree():
		var quedan := 0
		for p in %Plantas.get_children():
			if is_instance_valid(p) and not p.is_queued_for_deletion():
				quedan += 1
		if quedan == 0:
			return
		await get_tree().process_frame
