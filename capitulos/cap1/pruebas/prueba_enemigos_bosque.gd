extends Node
## Prueba de enemigos del bosque (e2 y e3): ninguno desaparece sin morir y ninguno se atasca.
## Ejecutar: godot --headless --path . res://capitulos/cap1/pruebas/prueba_enemigos_bosque.tscn --quit-after 200000
## Escenarios: (1) goblin de los ruidos de e2 (cae y huye), (2) goblin tutorial y oleada de e2 con el jugador cerca,
## (3) oleadas de e3 con el jugador cerca, (4) patrulla de cada spawn sin jugador.
## No toca la partida real: Partida.activa = false y guardado en user://pruebas/.

const SALAS := {
	"e2": "res://capitulos/cap1/escenas/c1_e2_sendero.tscn",
	"e3": "res://capitulos/cap1/escenas/c1_e3_bosque_marchito.tscn",
}
const VENTANA := 4.0       ## s sin moverse para considerar atasco
const UMBRAL := 4.0        ## px de desplazamiento minimo en la ventana
const PASO := 0.5
const A_VISTA := 500.0     ## px horizontales al jugador: dentro se considera "a la vista"

var _ejecutor := false
var _fallos := 0
var _auto_dialogo := false
var _rastro := {}          ## id -> {nombre, pos: Array[Vector2], vivo_ini, ...}
var _tabla: Array[String] = []

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	e.name = "EjecutorEnemigosBosque"
	get_tree().root.add_child.call_deferred(e)

func _process(_d: float) -> void:
	if _ejecutor and _auto_dialogo and DialogueManager.is_active:
		DialogueManager.next_line()

func _chk(cond: bool, texto: String) -> void:
	if cond:
		print("OK: ", texto)
	else:
		print("FALLO: ", texto)
		_fallos += 1

func _j() -> PersonajeBase:
	return get_tree().get_first_node_in_group("player") as PersonajeBase

func _director() -> DirectorEscena:
	for n in get_tree().current_scene.get_children():
		if n is DirectorEscena:
			return n
	return null

func _ir(clave: String) -> void:
	SceneManager.change_scene(SALAS[clave], "inicio")
	await SceneManager.escena_lista
	await get_tree().create_timer(0.3).timeout

func _esperar(cond: Callable, tiempo := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > tiempo * 1000.0:
			return false
		await get_tree().process_frame
	return true

func _tp(pos: Vector2) -> void:
	_j().global_position = pos
	_j().velocity = Vector2.ZERO

# ---------------------------------------------------------------------------
# Vigilancia: muestrea cada PASO s (tiempo de fisica) a todos los enemigos de la sala.
func _limite_inferior() -> float:
	var lim := 1500.0
	var cam := get_viewport().get_camera_2d()
	if cam and cam.limit_bottom < 100000:
		lim = float(cam.limit_bottom) + 200.0
	return lim

func _vigilar(segundos: float, etiqueta: String, ignorar_muerte := false) -> void:
	_rastro.clear()
	var t := 0.0
	var lim := _limite_inferior()
	while t < segundos:
		if _cond_fin.is_valid() and _cond_fin.call():
			break
		var t_fin := t + PASO
		while t < t_fin:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		for e in get_tree().get_nodes_in_group("enemigos"):
			if not is_instance_valid(e):
				continue
			var id := e.get_instance_id()
			if not _rastro.has(id):
				_rastro[id] = {"n": str(e.name), "pos": [], "dx": [], "estado": [], "vis": true, "esfumado": false, "caido": false, "fin": ""}
			var r: Dictionary = _rastro[id]
			var ci := e as CanvasItem
			var vivo: bool = int(e.get("estado_actual")) != Goblin.Estado.MUERTO if e.get("estado_actual") != null else true
			r.pos.append((e as Node2D).global_position)
			var jug := _j()
			r.dx.append(absf(jug.global_position.x - (e as Node2D).global_position.x) if jug else 9999.0)
			r.estado.append(int(e.get("estado_actual")) if e.get("estado_actual") != null else -1)
			if vivo and ci and r.dx[r.dx.size() - 1] < A_VISTA and (not ci.is_visible_in_tree() or ci.modulate.a < 0.05):
				r.vis = false
			if (e as Node2D).global_position.y > lim:
				r.caido = true
		# desaparecidos: estaban rastreados, ya no son validos y no murieron
		for id in _rastro.keys():
			var r: Dictionary = _rastro[id]
			if r.fin == "" and not is_instance_valid(instance_from_id(id)):
				r.fin = "liberado"
				var murio: bool = r.estado[r.estado.size() - 1] == Goblin.Estado.MUERTO
				if not murio and r.dx[r.dx.size() - 1] < A_VISTA:
					r.esfumado = true
	_informe(etiqueta, ignorar_muerte)

func _informe(etiqueta: String, _ignorar := false) -> void:
	print("--- ", etiqueta, " ---")
	var n_ventana := int(VENTANA / PASO)
	for id in _rastro.keys():
		var r: Dictionary = _rastro[id]
		var pos: Array = r.pos
		var maxdesp := 0.0
		var atasco_en := -1.0
		var i := 0
		while i + n_ventana < pos.size():
			# solo cuenta tramo "activo": PATRULLA(0) o PERSECUCION(1) todo el tramo
			var activo := true
			for k in range(i, i + n_ventana + 1):
				if r.estado[k] != Goblin.Estado.PATRULLA and r.estado[k] != Goblin.Estado.PERSECUCION:
					activo = false
				elif r.estado[k] == Goblin.Estado.PERSECUCION and r.dx[k] < 30.0:
					activo = false   # ya alcanzo al jugador: quieto es normal
			if activo:
				var mn := Vector2(INF, INF)
				var mx := Vector2(-INF, -INF)
				for k in range(i, i + n_ventana + 1):
					mn = mn.min(pos[k])
					mx = mx.max(pos[k])
				var desp := (mx - mn).length()
				if desp < UMBRAL and atasco_en < 0.0:
					atasco_en = i * PASO
				maxdesp = maxf(maxdesp, desp)
			i += 1
		var primero: Vector2 = pos[0]
		var ultimo: Vector2 = pos[pos.size() - 1]
		var estado_fin: String = "liberado/muerto" if r.fin != "" else "en escena"
		print("  %-22s ini=(%.0f,%.0f) fin=(%.0f,%.0f) %s oculto=%s caido=%s atasco=%s" % [
			r.n, primero.x, primero.y, ultimo.x, ultimo.y, estado_fin, not r.vis, r.caido,
			("t=%.1fs" % atasco_en) if atasco_en >= 0.0 else "no"])
		_chk(not r.esfumado, "%s: %s no se esfuma a la vista del jugador" % [etiqueta, r.n])
		_chk(r.vis, "%s: %s visible todo el tiempo" % [etiqueta, r.n])
		_chk(not r.caido, "%s: %s no cae bajo el limite" % [etiqueta, r.n])
		_chk(atasco_en < 0.0, "%s: %s sin atasco" % [etiqueta, r.n])

func _correr() -> void:
	Partida.ruta_guardado = "user://pruebas/partida.json"
	Partida.activa = false
	Engine.time_scale = 4.0   # <60 s reales; la fisica corre a paso fijo, solo se acelera el reloj
	DirAccess.make_dir_recursive_absolute("user://pruebas")
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	_auto_dialogo = true
	await _ir("e2")
	var d := _director()
	_chk(d != null, "e2 cargada")
	# (1) goblin de los ruidos: sale, y mientras exista debe verse; al terminar el dialogo debe huir, no esfumarse
	_chk(await _esperar(func(): return d.paso == "ruidos", 25.0), "e2: paso ruidos")
	await _vigilar_hasta(func(): return d.paso == "moverse", 20.0, "e2 goblin de los ruidos")
	_chk(await _esperar(func(): return d.paso == "moverse", 10.0), "e2: paso moverse")
	_j().invulnerable = true
	var x_ini := _j().global_position.x
	# (2) tutorial
	_tp(_j().global_position + Vector2(170, 0))
	_chk(await _esperar(func(): return d.paso == "saltar", 5.0), "e2: paso saltar")
	_j().accion_ejecutada.emit("salto")
	_tp(Vector2(d.get_node("%TroncoCaido").global_position.x + 90.0, _j().global_position.y))
	_chk(await _esperar(func(): return d.paso == "esperar_ataque_zona", 5.0), "e2: esperar_ataque_zona")
	_tp(Vector2(1050.0, _j().global_position.y))
	_chk(await _esperar(func(): return d.paso == "atacar", 5.0), "e2: atacar")
	_j().accion_ejecutada.emit("ataque_basico")
	_chk(await _esperar(func(): return d.paso == "dash", 5.0), "e2: dash")
	_j().accion_ejecutada.emit("dash")
	_chk(await _esperar(func(): return d.paso == "derrotar_criatura_tutorial", 5.0), "e2: derrotar criatura")
	await _vigilar(14.0, "e2 criatura tutorial (jugador cerca)")
	_tp(Vector2(x_ini + 60.0, _j().global_position.y))
	await _vigilar(10.0, "e2 criatura tutorial (jugador lejos, patrulla)")
	var ct = d.get("_criatura_tutorial")
	if is_instance_valid(ct):
		ct.queue_free()
	_chk(await _esperar(func(): return d.paso == "avanzar_a_oleada", 5.0), "e2: avanzar a oleada")
	_tp(Vector2(1550.0, _j().global_position.y))
	_chk(await _esperar(func(): return d.paso == "oleada", 5.0), "e2: oleada")
	await _vigilar(14.0, "e2 oleada (jugador cerca)")
	_tp(Vector2(x_ini + 60.0, _j().global_position.y))
	await _vigilar(10.0, "e2 oleada (jugador lejos, patrulla)")
	_matar_oleada(d.get_node("%Oleada"))
	await get_tree().process_frame
	# (3) e3
	await _ir_e3()
	print("RESULTADO: ", "FALLO (%d)" % _fallos if _fallos else "OK")
	get_tree().quit(1 if _fallos else 0)

func _matar_oleada(o: OleadaEnemigos) -> void:
	for e in o.enemigos.duplicate():
		if is_instance_valid(e):
			e.queue_free()

func _vigilar_hasta(cond: Callable, max_s: float, etiqueta: String) -> void:
	var fin := [false]
	_cond_fin = cond
	await _vigilar(max_s, etiqueta)
	_cond_fin = Callable()

var _cond_fin := Callable()

func _ir_e3() -> void:
	# Salta directo a e3 con el director real
	await _ir("e3")
	var d := _director()
	_chk(d != null, "e3 cargada")
	_chk(await _esperar(func(): return d.paso == "arbol", 15.0), "e3: paso arbol")
	_j().invulnerable = true
	var x_ini_e3 := _j().global_position.x
	await get_tree().create_timer(0.3).timeout
	d.get_node("%InteractuarArbol").interactuado.emit("arbol")
	_chk(await _esperar(func(): return d.paso == "oleada1", 15.0), "e3: oleada1")
	await get_tree().process_frame
	await _vigilar(14.0, "e3 oleada1 (jugador cerca)")
	_tp(Vector2(x_ini_e3, _j().global_position.y))
	await _vigilar(10.0, "e3 oleada1 (jugador lejos)")
	_j().accion_ejecutada.emit("habilidad_1")
	_matar_oleada(d.get_node("%Oleada1"))
	_chk(await _esperar(func(): return d.paso == "oleada2", 15.0), "e3: oleada2")
	await get_tree().process_frame
	await _vigilar(14.0, "e3 oleada2 (jugador cerca)")
	_tp(Vector2(x_ini_e3, _j().global_position.y))
	await _vigilar(10.0, "e3 oleada2 (jugador lejos)")
