extends Node
## Prueba T0 (base y contratos): Mundo, PuertaSala, SceneManager, EstadoJuego, DirectorEscena.
## Ejecutar: godot --headless --path . res://capitulos/cap1/pruebas/prueba_base.tscn --quit-after 3000
## La raíz de esta escena se libera al cambiar de escena, así que el trabajo lo hace un nodo hijo de /root.

const E1 := "res://capitulos/cap1/escenas/c1_e1_cabana.tscn"
const E2 := "res://capitulos/cap1/escenas/c1_e2_sendero.tscn"

var _ejecutor := false
var _fallos := 0

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	e.name = "EjecutorBase"
	get_tree().root.add_child.call_deferred(e)

func _chk(cond: bool, texto: String) -> void:
	if cond:
		print("OK: ", texto)
	else:
		print("FALLO: ", texto)
		_fallos += 1

func _director() -> DirectorEscena:
	for n in get_tree().current_scene.get_children():
		if n is DirectorEscena:
			return n
	return null

func _puerta(id: String) -> PuertaSala:
	for p in Mundo.puertas():
		if p.id == id:
			return p
	return null

func _ir(ruta: String, spawn: String) -> void:
	SceneManager.change_scene(ruta, spawn)
	await SceneManager.escena_lista

func _jugador() -> Node2D:
	return get_tree().get_first_node_in_group("player")

func _correr() -> void:
	Partida.ruta_guardado = "user://pruebas/partida.json"
	DirAccess.make_dir_recursive_absolute("user://pruebas")
	EstadoJuego.reiniciar()
	Mundo.reiniciar()

	# (a) e2 sin completar
	await _ir(E2, "inicio")
	await get_tree().create_timer(1.0).timeout
	_chk(Mundo.sala_actual == "c1_e2_sendero", "sala_actual == c1_e2_sendero")
	var izq := _puerta("izq")
	_chk(izq != null and izq.is_inside_tree(), "PuertaSala 'izq' creada y en el árbol")
	_chk(izq != null and not izq.habilitada, "puerta 'izq' bloqueada (sala no completa)")
	var d := _director()
	_chk(d != null and d.get("paso") == "caminar", "director paso == caminar (es '%s')" % [d.get("paso") if d else "?"])
	_chk(EstadoJuego.habilidades == ["ataque_basico", "dash"], "habilidades == [ataque_basico, dash] (%s)" % [EstadoJuego.habilidades])
	_chk(get_tree().current_scene.get_node_or_null("MundoRuntime/Spawn_desde_e3") != null, "spawn 'desde_e3' creado en ejecución")
	_chk(is_equal_approx(_jugador().global_position.x, _jugador().global_position.x) and _jugador().global_position.x < 400.0, "jugador en 'inicio' (x=%d)" % _jugador().global_position.x)
	_chk(not SceneManager.cambiando, "SceneManager.cambiando == false")

	# Guarda contra doble cambio de escena
	var antes := get_tree().current_scene
	SceneManager.change_scene(E2, "inicio")
	SceneManager.change_scene(E1, "inicio")   # debe ignorarse
	await SceneManager.escena_lista
	_chk(Mundo.sala_actual == "c1_e2_sendero", "segundo change_scene simultáneo ignorado")

	# (b) e2 completa + habilidad extra, entrar desde e3
	EstadoJuego.marcar_hecho("c1_e2_sendero", "completa")
	var h: Array[String] = ["habilidad_1", "__ninguna"]
	EstadoJuego.desbloquear_habilidades(h)
	_chk(not EstadoJuego.habilidades_desbloqueadas.has("__ninguna"), "desbloquear ignora ids '__'")
	await _ir(E2, "desde_e3")
	await get_tree().create_timer(0.5).timeout
	_chk(absf(_jugador().global_position.x - 2400.0) < 4.0, "jugador en x=2400 (x=%f)" % _jugador().global_position.x)
	_chk(EstadoJuego.habilidades.has("habilidad_1"), "habilidades contiene habilidad_1 (%s)" % [EstadoJuego.habilidades])
	izq = _puerta("izq")
	_chk(izq != null and izq.habilitada, "puerta 'izq' habilitada (sala completa)")

	# (c) spawn inexistente -> inicio
	await _ir(E2, "no_existe")
	_chk(SceneManager.current_spawn_door_id == "inicio", "spawn inexistente cae a 'inicio'")
	_chk(_jugador().global_position.x < 400.0, "jugador en 'inicio' tras fallback (x=%d)" % _jugador().global_position.x)

	# Diccionarios de EstadoJuego
	var dic := EstadoJuego.a_diccionario()
	var f0 := EstadoJuego.flags.duplicate(true)
	EstadoJuego.agregar_ingrediente("mandragora", 2)
	dic = EstadoJuego.a_diccionario()
	EstadoJuego.reiniciar()
	EstadoJuego.desde_diccionario(JSON.parse_string(JSON.stringify(dic)))
	_chk(EstadoJuego.flags == f0 and EstadoJuego.ingredientes.get("mandragora") == 2 and EstadoJuego.habilidades_desbloqueadas.has("habilidad_1"),
		"a_diccionario/desde_diccionario ida y vuelta (JSON)")

	# e1 -> e2 (primera pasada)
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	await _ir(E1, "inicio")
	await get_tree().create_timer(1.3).timeout
	var e1 := get_tree().current_scene
	_chk(Mundo.sala_actual == "c1_e1_cabana", "sala_actual == c1_e1_cabana")
	_chk(e1.get_node_or_null("MundoRuntime/Spawn_desde_e2") != null, "e1: spawn 'desde_e2' creado")
	_chk(Mundo.puertas().is_empty(), "e1: sin puertas creadas (la 'der' es existente)")
	var de1 := _director()
	DialogueManager.skip_dialogue()
	await get_tree().create_timer(2.6).timeout
	for id in ["frasco1", "frasco2", "recipiente", "silla", "lista"]:
		de1._on_interactuado(id)
	await get_tree().create_timer(3.0).timeout
	_chk(de1.get("_listo") == true, "e1: puerta habilitada tras ver todo")
	_jugador().global_position = e1.get_node("Salida/PuertaSalida").global_position
	var t0 := Time.get_ticks_msec()
	while Mundo.sala_actual != "c1_e2_sendero" and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await SceneManager.escena_lista if SceneManager.cambiando else get_tree().process_frame
	_chk(Mundo.sala_actual == "c1_e2_sendero", "e1 -> e2 por la puerta de la escena")
	await get_tree().create_timer(1.0).timeout
	var p2 := _puerta("izq")
	_chk(p2 != null and not p2.habilitada, "e2 primera pasada: puerta de vuelta bloqueada")
	_chk(_director().get("paso") == "caminar", "e2 primera pasada: paso == caminar")
	_chk(Mundo.visitadas.has("c1_e1_cabana") and Mundo.visitadas.has("c1_e2_sendero"), "visitadas e1 y e2")

	print("RESULTADO: ", "FALLO (%d)" % _fallos if _fallos else "OK")
	get_tree().quit(1 if _fallos else 0)
