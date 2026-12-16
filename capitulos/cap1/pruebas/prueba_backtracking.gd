extends Node
## Prueba TC (backtracking): primera pasada e1->fin con un bot, recorrido inverso en modo libre,
## recorrido de ida, regresión de sala sin completar, jefe sin epílogo y pickups persistentes.
## Ejecutar: godot --headless --path . res://capitulos/cap1/pruebas/prueba_backtracking.tscn --quit-after 200000
## No toca la partida real: Partida.activa = false y guardado en user://pruebas/. Restaura user://progreso.cfg.

const SALAS := {
	"e1": "res://capitulos/cap1/escenas/c1_e1_cabana.tscn",
	"e2": "res://capitulos/cap1/escenas/c1_e2_sendero.tscn",
	"e3": "res://capitulos/cap1/escenas/c1_e3_bosque_marchito.tscn",
	"e4": "res://capitulos/cap1/escenas/c1_e4_lumenar.tscn",
	"e5": "res://capitulos/cap1/escenas/c1_e5_plaza.tscn",
}
const IDS := {"e1": "c1_e1_cabana", "e2": "c1_e2_sendero", "e3": "c1_e3_bosque_marchito", "e4": "c1_e4_lumenar", "e5": "c1_e5_plaza"}
const DIALOGOS_ESPERADOS := ["c1_e1_vo", "c1_e2_ruidos", "c1_e2_fin", "c1_e3_emboscada", "c1_e3_marca", "c1_e4_colina",
	"c1_e5_despojados", "c1_e5_grieta", "c1_e5_grieta_2", "c1_e5_tras_jefe", "c1_e6_habitante", "c1_e6_kaelen"]

var _ejecutor := false
var _fallos := 0
var _auto_dialogo := false
var _log: Array[String] = []
var _progreso_bak := PackedByteArray()
var _progreso_existia := false

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	e.name = "EjecutorBacktracking"
	get_tree().root.add_child.call_deferred(e)

func _chk(cond: bool, texto: String) -> void:
	if cond:
		print("OK: ", texto)
	else:
		print("FALLO: ", texto)
		_fallos += 1

func _process(_d: float) -> void:
	if _ejecutor and _auto_dialogo and DialogueManager.is_active:
		DialogueManager.next_line()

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

func _j() -> PersonajeBase:
	return get_tree().get_first_node_in_group("player") as PersonajeBase

func _ir(clave: String, spawn: String) -> void:
	SceneManager.change_scene(SALAS[clave], spawn)
	await SceneManager.escena_lista

func _esperar(cond: Callable, tiempo := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > tiempo * 1000.0:
			return false
		await get_tree().process_frame
	return true

func _seg(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _tp(pos: Vector2) -> void:
	_j().global_position = pos
	_j().velocity = Vector2.ZERO

func _tp_x(x: float) -> void:
	_tp(Vector2(x, _j().global_position.y))

func _en(sala: String) -> bool:
	return Mundo.sala_actual == IDS[sala] and not SceneManager.cambiando

func _matar_oleada(o: OleadaEnemigos) -> void:
	for e in o.enemigos.duplicate():
		if is_instance_valid(e):
			e.queue_free()

func _hab_ok(d: DirectorEscena, sala: String) -> void:
	var a := EstadoJuego.habilidades.duplicate()
	var b := d.habilidades_iniciales.duplicate()
	a.sort()
	b.sort()
	_chk(a == b, "%s: habilidades de primera pasada == iniciales (%s)" % [sala, EstadoJuego.habilidades])

func _correr() -> void:
	Partida.ruta_guardado = "user://pruebas/partida.json"
	Partida.activa = false
	DirAccess.make_dir_recursive_absolute("user://pruebas")
	_progreso_existia = FileAccess.file_exists("user://progreso.cfg")
	if _progreso_existia:
		_progreso_bak = FileAccess.get_file_as_bytes("user://progreso.cfg")
	DialogueManager.dialogue_started.connect(func(p: String): _log.append(p.get_file().get_basename()))
	EstadoJuego.reiniciar()
	Mundo.reiniciar()

	await _primera_pasada()
	await _inverso()
	await _ida()
	await _regresion()
	await _jefe_sin_epilogo()
	await _pickup()

	# restaurar progreso real
	if _progreso_existia:
		var f := FileAccess.open("user://progreso.cfg", FileAccess.WRITE)
		f.store_buffer(_progreso_bak)
		f.close()
	elif FileAccess.file_exists("user://progreso.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://progreso.cfg"))
	print("RESULTADO: ", "FALLO (%d)" % _fallos if _fallos else "OK")
	get_tree().quit(1 if _fallos else 0)

# ---------------------------------------------------------------------------
func _primera_pasada() -> void:
	print("--- primera pasada ---")
	_auto_dialogo = true
	await _ir("e1", "inicio")
	var d := _director()
	_chk(Mundo.sala_actual == IDS.e1 and d != null, "e1 cargada")
	_chk(await _esperar(func(): return d._negro.color.a < 0.05 and not d.jugador.entrada_bloqueada, 15.0), "e1: intro termina")
	_hab_ok(d, "e1")
	await _seg(2.0)
	for id in ["frasco1", "frasco2", "recipiente", "silla", "lista"]:
		d._on_interactuado(id)
	_chk(await _esperar(func(): return d._listo, 10.0), "e1: puerta lista")
	_chk(d.completa(), "e1: completa() al terminar")
	_tp(d._puerta.global_position)
	_chk(await _esperar(func(): return _en("e2"), 10.0), "e1 -> e2")

	# e2
	await _seg(0.5)
	d = _director()
	_chk(_puerta("izq") != null and not _puerta("izq").habilitada, "e2: puerta de vuelta bloqueada")
	_hab_ok(d, "e2")
	var plantas: Array[String] = []
	for p in d.get_node("%Plantas").get_children():
		plantas.append(str(p.name))
	_chk(await _esperar(func(): return d.paso == "moverse", 25.0), "e2: paso moverse")
	_tp_x(_j().global_position.x + 170.0)
	_chk(await _esperar(func(): return d.paso == "saltar", 5.0), "e2: paso saltar")
	_j().accion_ejecutada.emit("salto")
	_tp_x(d.get_node("%TroncoCaido").global_position.x + 90.0)
	_chk(await _esperar(func(): return d.paso == "esperar_ataque_zona", 5.0), "e2: esperar_ataque_zona")
	_tp_x(1050.0)
	_chk(await _esperar(func(): return d.paso == "atacar", 5.0), "e2: atacar")
	_j().accion_ejecutada.emit("ataque_basico")
	_chk(await _esperar(func(): return d.paso == "dash", 5.0), "e2: dash")
	_j().accion_ejecutada.emit("dash")
	_chk(await _esperar(func(): return d.paso == "derrotar_criatura_tutorial", 5.0), "e2: derrotar criatura")
	if is_instance_valid(d._criatura_tutorial):
		d._criatura_tutorial.queue_free()
	_chk(await _esperar(func(): return d.paso == "avanzar_a_oleada", 5.0), "e2: avanzar a oleada")
	_tp_x(1550.0)
	_chk(await _esperar(func(): return d.paso == "oleada", 5.0), "e2: oleada")
	await get_tree().process_frame
	_matar_oleada(d.get_node("%Oleada"))
	_chk(await _esperar(func(): return d.paso == "plantas", 8.0), "e2: plantas")
	for pn in plantas:
		var nodo := d.get_node("%Plantas").get_node_or_null(pn) as Node2D
		if nodo and not nodo.is_queued_for_deletion():
			_tp(nodo.global_position)
			await _seg(0.5)
	_chk(await _esperar(func(): return d.paso == "salida", 15.0), "e2: salida abierta tras recoger plantas")
	_chk(d.completa(), "e2: completa()")
	_chk(EstadoJuego.ingredientes.size() > 0, "e2: ingredientes recogidos %s" % [EstadoJuego.ingredientes])
	_tp(d.get_node("%Salida").global_position)
	_chk(await _esperar(func(): return _en("e3"), 10.0), "e2 -> e3")

	# e3
	await _seg(0.5)
	d = _director()
	_hab_ok(d, "e3")
	_chk(await _esperar(func(): return d.paso == "arbol", 10.0), "e3: paso arbol")
	await _seg(0.3)
	d.get_node("%InteractuarArbol").interactuado.emit("arbol")
	_chk(await _esperar(func(): return d.paso == "oleada1", 15.0), "e3: oleada1")
	await get_tree().process_frame
	_j().accion_ejecutada.emit("habilidad_1")
	_matar_oleada(d.get_node("%Oleada1"))
	_chk(await _esperar(func(): return d.paso == "oleada2", 15.0), "e3: oleada2")
	await get_tree().process_frame
	_j().accion_ejecutada.emit("habilidad_1")
	_matar_oleada(d.get_node("%Oleada2"))
	_chk(await _esperar(func(): return d.paso == "raiz", 15.0), "e3: raiz")
	await _seg(0.3)
	d.get_node("%InteractuarRaiz").interactuado.emit("raiz")
	_chk(await _esperar(func(): return d.paso == "salida", 25.0), "e3: salida")
	_chk(d.completa(), "e3: completa()")
	_chk(EstadoJuego.flags.get("marca_muneca", false), "e3: marca_muneca")
	_tp(d.get_node("%Salida").global_position)
	_chk(await _esperar(func(): return _en("e4"), 10.0), "e3 -> e4")

	# e4 (transición automática a e5)
	await _seg(0.5)
	d = _director()
	_hab_ok(d, "e4")
	var t0 := Time.get_ticks_msec()
	while not _en("e5") and Time.get_ticks_msec() - t0 < 40000:
		if is_instance_valid(d) and d._tienda != null and not DialogueManager.is_active and not d.jugador.entrada_bloqueada:
			d._tienda.interactuado.emit("tienda")
		await _seg(0.5)
	_chk(_en("e5"), "e4 -> e5 automático")
	_chk(EstadoJuego.hecho(IDS.e4, "completa"), "e4: completa()")

	# e5
	await _seg(0.5)
	d = _director()
	_j().invulnerable = true
	_hab_ok(d, "e5")
	_chk(_puerta("izq") != null and not _puerta("izq").habilitada, "e5: puerta izq bloqueada en primera pasada")
	_chk(await _esperar(func(): return d.oleada.enemigos.size() > 0 and not DialogueManager.is_active and not d.jugador.entrada_bloqueada, 40.0), "e5: despojados listos")
	_matar_oleada(d.oleada)
	_chk(await _esperar(func(): return d.hecho("despojados"), 10.0), "e5: hecho despojados")
	_chk(await _esperar(func(): return d._guardian != null and is_instance_valid(d._guardian) and not DialogueManager.is_active and not d.jugador.entrada_bloqueada, 40.0), "e5: jefe emerge")
	await _seg(1.5)
	t0 = Time.get_ticks_msec()
	while not d.hecho("jefe") and Time.get_ticks_msec() - t0 < 10000:
		if is_instance_valid(d._guardian):
			d._guardian.derrotado.emit()
		await _seg(0.4)
	_chk(d.hecho("jefe") and EstadoJuego.flags.get("c1_jefe_derrotado", false), "e5: hecho jefe + c1_jefe_derrotado")
	_chk(await _esperar(func(): return get_tree().current_scene != null and get_tree().current_scene.scene_file_path.ends_with("c1_fin.tscn") and not SceneManager.cambiando, 80.0), "e5 -> c1_fin")
	_chk(EstadoJuego.hecho(IDS.e5, "epilogo") and EstadoJuego.hecho(IDS.e5, "completa"), "e5: epilogo + completa")
	_auto_dialogo = false
	_chk(_log == DIALOGOS_ESPERADOS, "diálogos de la primera pasada idénticos: %s" % [_log])

# ---------------------------------------------------------------------------
func _sin_secuencia(sala: String, segundos := 2.0) -> void:
	var n := _log.size()
	await _seg(segundos)
	var d := _director()
	_chk(_log.size() == n and not DialogueManager.is_active, "%s: sin diálogos en %.0f s" % [sala, segundos])
	_chk(d != null and not d.jugador.entrada_bloqueada and not d.en_secuencia, "%s: jugador libre y sin secuencia" % sala)

func _inverso() -> void:
	print("--- inverso ---")
	_log.clear()
	await _ir("e5", "inicio")
	var d := _director()
	_chk(await _esperar(func(): return not d.en_secuencia, 5.0), "e5: libre")
	_chk(not d.barrera.visible and not d.grieta.visible, "e5: barrera y grieta ocultas")
	var civiles_ok := true
	for c in d._casa:
		civiles_ok = civiles_ok and c.visible
	_chk(civiles_ok, "e5: civiles visibles")
	_chk(d.pos_jefe.get_child_count() == 0, "e5: sin jefe instanciado")
	_chk(_puerta("izq") != null and _puerta("izq").habilitada, "e5: puerta izq abierta")
	await _sin_secuencia("e5", 5.0)
	_chk(Mundo.sala_actual == IDS.e5, "e5: sigue en la plaza tras 5 s (no va a c1_fin)")
	var cadena := [["e5", "e4", "desde_e5"], ["e4", "e3", "desde_e4"], ["e3", "e2", "desde_e3"], ["e2", "e1", "desde_e2"]]
	for par in cadena:
		var p := _puerta("izq")
		_chk(p != null and p.habilitada, "%s: puerta izq habilitada" % par[0])
		if p == null:
			return
		_tp(p.global_position)
		var destino: String = par[1]
		_chk(await _esperar(func(): return _en(destino), 10.0), "%s -> %s por la puerta" % [par[0], par[1]])
		await _seg(0.4)
		var sp: Vector2 = load("res://capitulos/cap1/mundo_cap1.gd").SALAS[IDS[destino]].spawns[par[2]]
		_chk(absf(_j().global_position.x - sp.x) < 8.0, "%s: jugador en spawn %s (x=%.1f vs %.1f)" % [destino, par[2], _j().global_position.x, sp.x])
		d = _director()
		match destino:
			"e4":
				_chk(d._tienda != null and not d._tienda.habilitado, "e4: tienda deshabilitada")
			"e3":
				_chk(d.get_node("%Salida").monitoring, "e3: Salida monitoring")
				_chk(not d.has_node("%BloqueoSalida"), "e3: sin BloqueoSalida")
				_chk(d.get_node("%Oleada1").enemigos.is_empty() and d.get_node("%Oleada2").enemigos.is_empty(), "e3: sin enemigos")
			"e2":
				await get_tree().process_frame
				var vivos := 0
				for pl in d.get_node("%Plantas").get_children():
					if not pl.is_queued_for_deletion():
						vivos += 1
				_chk(vivos == 0, "e2: plantas recogidas no reaparecen (vivas=%d)" % vivos)
				_chk(d.get_node("%Salida").monitoring and not d.has_node("%BloqueoSalida"), "e2: salida abierta")
			"e1":
				_chk(d._negro.color.a == 0.0 and d._listo, "e1: sin negro y puerta lista")
		await _sin_secuencia(destino, 2.0)
		_chk(_puerta("der") == null or _puerta("der").habilitada, "%s: puertas abiertas" % destino)

func _ida() -> void:
	print("--- ida ---")
	var d := _director()   # e1
	_tp(d._puerta.global_position)
	_chk(await _esperar(func(): return _en("e2"), 10.0), "ida e1 -> e2")
	await _seg(1.0)
	d = _director()
	_tp(d.get_node("%Salida").global_position)
	_chk(await _esperar(func(): return _en("e3"), 10.0), "ida e2 -> e3")
	await _seg(1.0)
	d = _director()
	_tp(d.get_node("%Salida").global_position)
	_chk(await _esperar(func(): return _en("e4"), 10.0), "ida e3 -> e4")
	await _seg(1.5)
	var p := _puerta("der")
	_chk(p != null and p.habilitada, "e4: puerta der abierta")
	var n := _log.size()
	_tp(p.global_position)
	_chk(await _esperar(func(): return _en("e5"), 10.0), "ida e4 -> e5")
	await _seg(5.0)
	d = _director()
	_chk(Mundo.sala_actual == IDS.e5 and not d.barrera.visible and not d.grieta.visible, "e5: barrera/grieta ocultas, sigue en e5 tras 5 s")
	_chk(_log.size() == n, "ida: sin diálogos en todo el recorrido")

func _regresion() -> void:
	print("--- regresión ---")
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	await _ir("e2", "inicio")
	await _seg(1.0)
	_chk(_puerta("izq") != null and not _puerta("izq").habilitada, "regresión e2: puerta izq bloqueada")
	_chk(_director().paso == "caminar", "regresión e2: paso == caminar (%s)" % _director().paso)

func _jefe_sin_epilogo() -> void:
	print("--- jefe sin epílogo ---")
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	for s in ["e1", "e2", "e3", "e4"]:
		EstadoJuego.marcar_hecho(IDS[s], "completa")
	EstadoJuego.marcar_hecho(IDS.e5, "despojados")
	EstadoJuego.marcar_hecho(IDS.e5, "jefe")
	EstadoJuego.flags["c1_jefe_derrotado"] = true
	DialogueManager.skip_dialogue()
	await _ir("e5", "inicio")
	DialogueManager.skip_dialogue()   # resto de la sala anterior, si lo hubiera
	_log.clear()
	_chk(await _esperar(func(): return DialogueManager.is_active, 4.0), "e5 jefe sin epílogo: diálogo en < 4 s")
	_chk(_log.has("c1_e5_tras_jefe") and not _log.has("c1_e5_grieta"), "e5: solo epílogo (%s)" % [_log])
	DialogueManager.skip_dialogue()

func _pickup() -> void:
	print("--- pickup ---")
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	await _ir("e2", "inicio")
	await _seg(0.8)
	var d := _director()
	var planta := d.get_node("%Plantas").get_child(0) as Node2D
	var nombre := str(planta.name)
	var antes := EstadoJuego.ingredientes.duplicate()
	_tp(planta.global_position)
	await _seg(0.6)
	_chk(EstadoJuego.ingredientes != antes, "pickup: ingrediente sumado")
	_chk(EstadoJuego.hecho(IDS.e2, "pickup/Plantas/" + nombre), "pickup: hecho pickup/Plantas/%s guardado" % nombre)
	await _ir("e2", "inicio")
	await _seg(0.5)
	d = _director()
	_chk(d.get_node("%Plantas").get_node_or_null(nombre) == null or d.get_node("%Plantas").get_node(nombre).is_queued_for_deletion(), "pickup: %s no reaparece al recargar" % nombre)
	_chk(d.get_node("%Plantas").get_child_count() >= 1, "pickup: las demás plantas siguen")
