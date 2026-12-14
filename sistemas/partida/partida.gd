extends Node
## Autoload Partida: persistencia y ciclo de vida (nueva/continuar, JSON versionado,
## checkpoints, reaparecer, guardado al pausar). Es el único sitio que escribe la partida.

signal guardado(ok: bool)

const VERSION := 1
const JUEGO := "aetheria"

## Las pruebas lo cambian a user://pruebas/partida.json
var ruta_guardado := "user://partida.json"
## true tras nueva_partida()/continuar(); si es false, NUNCA escribe en disco.
var activa := false
var posicion := {"sala": "", "spawn": ""}
var checkpoint := {"sala": "", "spawn": ""}
var tiempo_jugado := 0.0

var _ultimo_autoguardado := -100.0
var _reapareciendo := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SceneManager.escena_lista.connect(_on_escena_lista)

func _process(delta: float) -> void:
	if activa and not get_tree().paused and Mundo.sala_actual != "":
		tiempo_jugado += delta

# ----------------------------------------------------------------------------
# Consulta
# ----------------------------------------------------------------------------

func hay_partida() -> bool:
	var r := _leer_mejor()
	return r.ok and not r.incompatible

func resumen() -> Dictionary:
	var res := {"existe": false, "incompatible": false, "sala_nombre": "", "tiempo": 0.0, "cap1_completado": false, "fecha": ""}
	var r := _leer_mejor()
	if r.incompatible:
		res.existe = true
		res.incompatible = true
		return res
	if not r.ok:
		return res
	var d: Dictionary = r.datos
	res.existe = true
	res.sala_nombre = Mundo.nombre_sala(_sala_valida(d.get("posicion", {}).get("sala", "")))
	res.tiempo = float(d.get("tiempo_jugado", 0.0))
	res.cap1_completado = bool(d.get("estado", {}).get("flags", {}).get("cap1_completado", false))
	res.fecha = str(d.get("guardado_en", ""))
	return res

# ----------------------------------------------------------------------------
# Ciclo de vida
# ----------------------------------------------------------------------------

func nueva_partida() -> void:
	var completado := bool(EstadoJuego.flags.get("cap1_completado", false)) or _progreso_antiguo()
	EstadoJuego.reiniciar()
	if completado:
		EstadoJuego.flags["cap1_completado"] = true
	Mundo.reiniciar()
	tiempo_jugado = 0.0
	activa = true
	var ini := _sala_inicial()
	checkpoint = {"sala": ini, "spawn": "inicio"}
	posicion = {"sala": ini, "spawn": "inicio"}
	EstadoJuego.guardar_instantanea()
	SceneManager.change_scene(Mundo.ruta_de(ini), "inicio", false, "fundido")

func continuar() -> bool:
	if not cargar():
		return false
	SceneManager.change_scene(Mundo.ruta_de(posicion.sala), posicion.spawn, false, "fundido")
	return true

## Lee, valida y migra; aplica en EstadoJuego/Mundo/Partida.
func cargar() -> bool:
	var r := _leer_mejor(true)
	if not r.ok or r.incompatible:
		return false
	var d: Dictionary = r.datos
	EstadoJuego.desde_diccionario(d.get("estado", {}))
	Mundo.desde_diccionario(d.get("mundo", {}))
	tiempo_jugado = float(d.get("tiempo_jugado", 0.0))
	posicion = _par_valido(d.get("posicion", {}))
	checkpoint = _par_valido(d.get("checkpoint", {}))
	EstadoJuego.reintentando = false
	EstadoJuego.guardar_instantanea()
	activa = true
	return true

func guardar(_motivo := "", _forzar := false) -> bool:
	if not activa:
		return false
	var d := {
		"version": VERSION,
		"juego": JUEGO,
		"guardado_en": Time.get_datetime_string_from_system(),
		"tiempo_jugado": snappedf(tiempo_jugado, 0.1),
		"posicion": posicion.duplicate(),
		"checkpoint": checkpoint.duplicate(),
		"estado": EstadoJuego.a_diccionario(),
		"mundo": Mundo.a_diccionario(),
	}
	var ok := _escribir_atomico(JSON.stringify(d, "\t"))
	guardado.emit(ok)
	return ok

## Con límite de una vez cada 2 s; no hace nada si !activa o hay un cambio de escena en curso.
func autoguardar(motivo: String) -> void:
	if not activa or SceneManager.cambiando:
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - _ultimo_autoguardado < 2.0:
		return
	_ultimo_autoguardado = ahora
	if Mundo.sala_actual != "" and posicion.sala == "":
		posicion = {"sala": Mundo.sala_actual, "spawn": Mundo.spawn_entrada}
	guardar(motivo)

func borrar() -> void:
	for ext in ["", ".bak", ".tmp", ".corrupto"]:
		if FileAccess.file_exists(ruta_guardado + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_guardado + ext))
	activa = false

func _on_escena_lista(_ruta: String, _spawn: String) -> void:
	if not activa or Mundo.sala_actual == "":
		return
	posicion = {"sala": Mundo.sala_actual, "spawn": Mundo.spawn_entrada}
	guardar("sala")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not activa:
			return
		if SceneManager.cambiando and SceneManager.destino.ruta != "":
			posicion = {"sala": Mundo.id_de_ruta(SceneManager.destino.ruta), "spawn": SceneManager.destino.spawn}
		elif Mundo.sala_actual != "":
			posicion = {"sala": Mundo.sala_actual, "spawn": Mundo.spawn_entrada}
		guardar("pausa", true)

# ----------------------------------------------------------------------------
# Checkpoints y muerte
# ----------------------------------------------------------------------------

func activar_checkpoint(cp: Node) -> void:
	var cid: String = cp.get_door_id()
	checkpoint = {"sala": Mundo.sala_actual, "spawn": cid}
	Mundo.checkpoints_activados[cid] = Mundo.sala_actual
	Mundo.descubrimiento_cambiado.emit()
	EstadoJuego.guardar_instantanea()
	if activa and Mundo.sala_actual != "":
		posicion = {"sala": Mundo.sala_actual, "spawn": Mundo.spawn_entrada}
		guardar("checkpoint", true)

func reaparecer(director: Node) -> void:
	if SceneManager.cambiando or _reapareciendo:
		return
	if DialogueManager.is_active:
		DialogueManager.skip_dialogue()
	var cp := checkpoint
	if not activa or cp.sala == "" or not Mundo.existe(cp.sala):
		EstadoJuego.reintentar_escena()     # comportamiento de siempre (F6, pruebas)
		return
	if cp.sala == Mundo.sala_actual and director.has_method("es_libre") and director.es_libre() \
			and _pos_spawn(cp.spawn) != null:
		_reapareciendo = true
		await _reaparicion_suave(director, _pos_spawn(cp.spawn))
		_reapareciendo = false
		return
	EstadoJuego.reintentando = true
	EstadoJuego.restaurar_instantanea()
	SceneManager.change_scene(Mundo.ruta_de(cp.sala), cp.spawn, false, "fundido")

func _reaparicion_suave(director: Node, pos: Variant) -> void:
	await SceneManager.fundido(1.0, 0.4)
	var j = director.jugador
	if is_instance_valid(j):
		j.revivir(pos)
		var cam := j.find_child("Camera2D", true, false) as Camera2D
		if cam:
			cam.reset_smoothing()
	await SceneManager.fundido(0.0, 0.4)

## Posición global de un spawn (spawn normal o punto de guardado) de la sala actual; null si no existe.
func _pos_spawn(spawn_id: String) -> Variant:
	for n in get_tree().get_nodes_in_group("spawn_points"):
		if n is Node2D and n.has_method("get_door_id") and n.get_door_id() == spawn_id:
			return (n as Node2D).global_position
	return null

func al_completar_capitulo(_n: int) -> void:
	var s := {"sala": "c1_e5_plaza", "spawn": "cp_e5_fuente"}
	if not Mundo.existe(s.sala):
		s = {"sala": _sala_inicial(), "spawn": "inicio"}
	posicion = s.duplicate()
	checkpoint = s.duplicate()
	guardar("fin_capitulo", true)

# ----------------------------------------------------------------------------
# Disco
# ----------------------------------------------------------------------------

func _sala_inicial() -> String:
	var sc: Script = load(Mundo.CAPITULOS[0])
	return str(sc.get_script_constant_map().get("SALA_INICIAL", "c1_e1_cabana"))

func _sala_valida(sala: Variant) -> String:
	var s := str(sala)
	return s if Mundo.existe(s) else _sala_inicial()

func _par_valido(p: Variant) -> Dictionary:
	var d: Dictionary = p if p is Dictionary else {}
	var sala := str(d.get("sala", ""))
	if not Mundo.existe(sala):
		return {"sala": _sala_inicial(), "spawn": "inicio"}
	var spawn := str(d.get("spawn", "inicio"))
	return {"sala": sala, "spawn": spawn if spawn != "" else "inicio"}

func _progreso_antiguo() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://progreso.cfg") != OK:
		return false
	return bool(cfg.get_value("progreso", "cap1_completado", false))

## Lee un archivo. Devuelve {ok, incompatible, datos}.
func _leer(ruta: String) -> Dictionary:
	var r := {"ok": false, "incompatible": false, "datos": {}}
	if not FileAccess.file_exists(ruta):
		return r
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return r
	var txt := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(txt) != OK or not (json.data is Dictionary):
		return r
	var d: Dictionary = json.data
	if not (d.get("version") is float or d.get("version") is int):
		return r
	if not (d.get("estado") is Dictionary) or not (d.get("posicion") is Dictionary):
		return r
	var v := int(d.version)
	if v > VERSION:
		r.incompatible = true
		return r
	d = _migrar(d)
	r.ok = true
	r.datos = d
	return r

## Principal; si falla, .bak. `limpiar`: si ambos fallan, renombra la principal a .corrupto.
func _leer_mejor(limpiar := false) -> Dictionary:
	var r := _leer(ruta_guardado)
	if r.ok or r.incompatible:
		return r
	var b := _leer(ruta_guardado + ".bak")
	if b.ok or b.incompatible:
		return b
	if limpiar and FileAccess.file_exists(ruta_guardado):
		var destino := ruta_guardado + ".corrupto"
		if FileAccess.file_exists(destino):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(destino))
		DirAccess.rename_absolute(ProjectSettings.globalize_path(ruta_guardado), ProjectSettings.globalize_path(destino))
		push_warning("Partida: guardado ilegible, movido a .corrupto")
	return r

## Encadena v<n> -> v<n+1>. Hoy no hay nada que migrar.
func _migrar(d: Dictionary) -> Dictionary:
	return d

func _escribir_atomico(texto: String) -> bool:
	var dir := ruta_guardado.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var tmp := ruta_guardado + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Partida: no se pudo abrir %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(texto)
	f.flush()
	f.close()
	# La principal solo pasa a .bak si es legible (no copiar un archivo roto sobre el respaldo).
	if FileAccess.file_exists(ruta_guardado) and _leer(ruta_guardado).ok:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(ruta_guardado), ProjectSettings.globalize_path(ruta_guardado + ".bak"))
	var e := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(ruta_guardado))
	if e != OK:
		push_warning("Partida: no se pudo renombrar el guardado (error %d)" % e)
		return false
	return true
