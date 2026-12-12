extends Node
## Prueba TA (guardado, checkpoints, reaparición). Guarda SOLO en user://pruebas/.
## Ejecutar: godot --headless --path . res://capitulos/cap1/pruebas/prueba_guardado.tscn --quit-after 6000
## La raíz de esta escena se libera al cambiar de escena: el trabajo lo hace un nodo hijo de /root.

const E2 := "res://capitulos/cap1/escenas/c1_e2_sendero.tscn"
const E3 := "res://capitulos/cap1/escenas/c1_e3_bosque_marchito.tscn"
const RUTA := "user://pruebas/partida.json"

var _ejecutor := false
var _fallos := 0

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	e.name = "EjecutorGuardado"
	get_tree().root.add_child.call_deferred(e)

func _chk(cond: bool, texto: String) -> void:
	if cond:
		print("OK: ", texto)
	else:
		print("FALLO: ", texto)
		_fallos += 1

func _escribir(ruta: String, txt: String) -> void:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(txt)
	f.close()

func _limpiar() -> void:
	for ext in ["", ".bak", ".tmp", ".corrupto"]:
		if FileAccess.file_exists(RUTA + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA + ext))

func _director() -> DirectorEscena:
	for n in get_tree().current_scene.get_children():
		if n is DirectorEscena:
			return n
	return null

func _jugador() -> PersonajeBase:
	return get_tree().get_first_node_in_group("player") as PersonajeBase

func _ir(ruta: String, spawn: String) -> void:
	SceneManager.change_scene(ruta, spawn)
	await SceneManager.escena_lista

func _correr() -> void:
	Partida.ruta_guardado = RUTA
	DirAccess.make_dir_recursive_absolute("user://pruebas")
	_limpiar()
	Partida.activa = false
	EstadoJuego.reiniciar()
	Mundo.reiniciar()

	# 0. Sin activar nunca escribe
	_chk(not Partida.guardar(), "guardar() sin activa devuelve false")
	_chk(not FileAccess.file_exists(RUTA), "sin activa no se escribe archivo")
	_chk(not Partida.hay_partida(), "hay_partida() false sin archivo")

	# 1. Ida y vuelta
	EstadoJuego.flags = {"marca_muneca": true, "c1_e2_sendero/completa": true}
	EstadoJuego.ingredientes = {"mandragora": 2, "musgo_lunar": 1}
	EstadoJuego.habilidades_desbloqueadas.assign(["ataque_basico", "dash"])
	Mundo.visitadas = {"c1_e1_cabana": true, "c1_e2_sendero": true}
	Mundo.checkpoints_activados = {"cp_e2_entrada": "c1_e2_sendero"}
	Partida.activa = true
	Partida.tiempo_jugado = 1834.2
	Partida.posicion = {"sala": "c1_e3_bosque_marchito", "spawn": "inicio"}
	Partida.checkpoint = {"sala": "c1_e3_bosque_marchito", "spawn": "cp_e3_entrada"}
	var ef := EstadoJuego.a_diccionario()
	var em := Mundo.a_diccionario()
	_chk(Partida.guardar("prueba"), "guardar() true")
	_chk(Partida.hay_partida(), "hay_partida() true")
	var res := Partida.resumen()
	_chk(res.existe and res.sala_nombre == Mundo.nombre_sala("c1_e3_bosque_marchito") and absf(res.tiempo - 1834.2) < 0.2, "resumen() -> %s" % [res])
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	Partida.posicion = {"sala": "", "spawn": ""}
	Partida.activa = false
	_chk(Partida.cargar(), "cargar() true")
	_chk(EstadoJuego.a_diccionario() == ef, "estado idéntico tras ida y vuelta (%s)" % [EstadoJuego.a_diccionario()])
	_chk(Mundo.a_diccionario() == em, "mundo idéntico tras ida y vuelta")
	_chk(Partida.posicion.sala == "c1_e3_bosque_marchito" and Partida.checkpoint.spawn == "cp_e3_entrada", "posicion/checkpoint restaurados")
	_chk(Partida.activa, "activa true tras cargar")
	_chk(typeof(EstadoJuego.ingredientes["mandragora"]) == TYPE_INT, "ingredientes son int")

	# 2. Corrupción: principal rota -> .bak
	Partida.guardar("segunda")    # crea .bak (copia de la primera)
	_chk(FileAccess.file_exists(RUTA + ".bak"), "existe .bak tras segundo guardado")
	_escribir(RUTA, "{roto")
	_chk(Partida.hay_partida(), "hay_partida() true con principal rota (usa .bak)")
	_chk(Partida.cargar(), "cargar() true desde .bak")
	_escribir(RUTA, "{roto")
	_escribir(RUTA + ".bak", "tambien roto")
	_chk(not Partida.cargar(), "cargar() false con ambos rotos")
	_chk(FileAccess.file_exists(RUTA + ".corrupto"), "existe .corrupto")
	_chk(not Partida.hay_partida(), "hay_partida() false con ambos rotos")
	# un guardado nuevo no copia un archivo roto al .bak
	Partida.activa = true
	_chk(Partida.guardar("recuperar"), "guardar() tras corrupción")
	_chk(Partida.hay_partida(), "hay_partida() true tras recuperar")

	# 3. Versión desconocida
	_escribir(RUTA, JSON.stringify({"version": 99, "estado": {}, "posicion": {}}))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA + ".bak"))
	_chk(not Partida.cargar(), "versión 99: cargar() false")
	_chk(Partida.resumen().incompatible, "versión 99: resumen().incompatible")
	_chk(not Partida.hay_partida(), "versión 99: hay_partida() false")
	var txt := FileAccess.get_file_as_string(RUTA)
	_chk(txt.contains("99"), "versión 99: archivo intacto (no se sobrescribe)")
	_limpiar()

	# 4. Nueva partida limpia
	EstadoJuego.flags = {"basura": true, "cap1_completado": true}
	EstadoJuego.ingredientes = {"x": 1}
	Mundo.visitadas = {"c1_e5_plaza": true}
	Partida.nueva_partida()
	_chk(not EstadoJuego.flags.has("basura") and EstadoJuego.ingredientes.is_empty(), "nueva_partida limpia estado")
	_chk(EstadoJuego.flags.get("cap1_completado", false), "nueva_partida conserva cap1_completado")
	_chk(Mundo.visitadas.is_empty() and Partida.tiempo_jugado == 0.0 and Partida.activa, "nueva_partida limpia mundo/tiempo y activa")
	_chk(Partida.checkpoint.sala == "c1_e1_cabana" and Partida.posicion.spawn == "inicio", "nueva_partida: sala inicial")
	await SceneManager.escena_lista
	_chk(Mundo.sala_actual == "c1_e1_cabana", "nueva_partida carga la cabaña")
	await get_tree().create_timer(0.5).timeout
	_chk(FileAccess.file_exists(RUTA), "autoguardado al entrar en sala escribió archivo")
	_chk(Partida.hay_partida() and Partida.continuar(), "continuar() true (recarga cabaña)")
	await SceneManager.escena_lista
	_chk(Mundo.sala_actual == "c1_e1_cabana", "continuar() coloca en la sala guardada")

	# 5. Reaparición suave: e2 completa
	EstadoJuego.marcar_hecho("c1_e2_sendero", "completa")
	await _ir(E2, "inicio")
	await get_tree().create_timer(1.0).timeout
	var d := _director()
	var j := _jugador()
	d.en_secuencia = false         # (la rama libre de los directores la aporta TC; aquí se fuerza)
	j.entrada_bloqueada = false
	var cp := Mundo.punto("cp_e2_entrada")
	_chk(cp != null, "punto cp_e2_entrada existe")
	if cp:
		j.global_position = cp.global_position
		await get_tree().create_timer(0.3).timeout
		_chk(Partida.checkpoint.spawn == "cp_e2_entrada" and Partida.checkpoint.sala == "c1_e2_sendero", "checkpoint activado al tocarlo (%s)" % [Partida.checkpoint])
		_chk(Mundo.checkpoints_activados.has("cp_e2_entrada"), "Mundo.checkpoints_activados lo registra")
		j.global_position = Vector2(800, cp.global_position.y)
		await get_tree().create_timer(0.2).timeout
		var escena := get_tree().current_scene
		j.morir()
		await get_tree().create_timer(3.0).timeout
		_chk(get_tree().current_scene == escena, "suave: misma instancia de escena")
		_chk(not j.is_dead, "suave: no está muerto")
		_chk(j.vida_actual == j.vida_maxima, "suave: vida llena")
		_chk(absf(j.global_position.x - cp.global_position.x) < 8.0, "suave: en el checkpoint (x=%d)" % j.global_position.x)

	# 6. Reaparición dura: e3 sin completa
	await _ir(E3, "inicio")
	await get_tree().create_timer(0.8).timeout
	j = _jugador()
	var cp3 := Mundo.punto("cp_e3_entrada")
	_chk(cp3 != null, "punto cp_e3_entrada existe")
	if cp3:
		var x3: float = cp3.global_position.x
		j.global_position = cp3.global_position
		await get_tree().create_timer(0.3).timeout
		_chk(Partida.checkpoint.spawn == "cp_e3_entrada", "checkpoint e3 activado")
		var escena3 := get_tree().current_scene
		var d3 := _director()
		d3.set("paso", "zzz")
		j.morir()
		await SceneManager.escena_lista
		await get_tree().create_timer(0.3).timeout
		_chk(get_tree().current_scene != escena3, "dura: escena recargada (instancia distinta)")
		j = _jugador()
		_chk(not j.is_dead and absf(j.global_position.x - x3) < 8.0, "dura: jugador en el cp (x=%d)" % j.global_position.x)
		_chk(_director().get("paso") != "zzz", "dura: director reiniciado (paso=%s)" % [_director().get("paso")])

	# 7. Pausa
	Partida.posicion = {"sala": "", "spawn": ""}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	Partida.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_chk(FileAccess.file_exists(RUTA), "pausa: archivo escrito")
	_chk(Partida.posicion.sala == Mundo.sala_actual and Mundo.sala_actual != "", "pausa: posicion.sala == sala_actual (%s)" % Partida.posicion.sala)

	_limpiar()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://pruebas"))
	print("RESULTADO: ", "FALLO" if _fallos > 0 else "OK", " (fallos=%d)" % _fallos)
	get_tree().quit(1 if _fallos > 0 else 0)
