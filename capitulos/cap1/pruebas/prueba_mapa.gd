extends Node
## Prueba TB (mapa y minimapa).
## godot --headless --path . res://capitulos/cap1/pruebas/prueba_mapa.tscn --quit-after 3000
## El trabajo lo hace un nodo hijo de /root (la raíz de esta escena se libera al cambiar de escena).

const E2 := "res://capitulos/cap1/escenas/c1_e2_sendero.tscn"
const DLG := "res://sistemas/dialogue_system/dialogues/cap1/c1_e1_frasco1.json"

var _ejecutor := false
var _fallos := 0

func _ready() -> void:
	if _ejecutor:
		_correr()
		return
	var e := Node.new()
	e.set_script(get_script())
	e.set("_ejecutor", true)
	e.name = "EjecutorMapa"
	get_tree().root.add_child.call_deferred(e)

func _chk(cond: bool, texto: String) -> void:
	if cond:
		print("OK: ", texto)
	else:
		print("FALLO: ", texto)
		_fallos += 1

func _pantalla() -> PantallaMapa:
	for n in Hud.find_children("*", "PantallaMapa", true, false):
		return n
	return null

func _pulsar(accion: String) -> void:
	await get_tree().process_frame   # alinear con el inicio del frame: just_pressed se evalúa en _process
	Input.action_press(accion)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(accion)
	await get_tree().process_frame
	await get_tree().process_frame

func _correr() -> void:
	Partida.ruta_guardado = "user://pruebas/partida.json"
	DirAccess.make_dir_recursive_absolute("user://pruebas")
	EstadoJuego.reiniciar()
	Mundo.reiniciar()
	# 1) visitadas e1 y e2; cargar e2
	Mundo.visitadas["c1_e1_cabana"] = true
	SceneManager.change_scene(E2, "inicio")
	await SceneManager.escena_lista
	await get_tree().create_timer(0.5).timeout
	_chk(Mundo.visitadas.has("c1_e1_cabana") and Mundo.visitadas.has("c1_e2_sendero"), "visitadas e1 y e2")
	_chk(Hud.visible, "Hud visible en e2")
	var pm := _pantalla()
	_chk(pm != null, "PantallaMapa existe en el Hud")
	_chk(InputMap.has_action("mapa"), "acción 'mapa' registrada")
	_chk(not get_tree().paused and not pm.visible, "mapa cerrado al inicio")
	# 2) abrir / cerrar con la acción
	var t := 0.0
	while (Hud.jugador.entrada_bloqueada or DialogueManager.is_active) and t < 1.0:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	print("(libre tras ", t, " s)")
	# El director de e2 mantiene su diálogo de introducción: se fuerza el estado libre para probar el mapa aislado.
	DialogueManager.is_active = false
	Hud.jugador.entrada_bloqueada = false
	await _pulsar("mapa")
	_chk(get_tree().paused and pm.visible, "acción mapa abre: juego en pausa y pantalla visible")
	await _pulsar("mapa")
	_chk(not get_tree().paused and not pm.visible, "acción mapa otra vez cierra y reanuda")
	await _pulsar("mapa")
	await _pulsar("ui_cancel")
	_chk(not get_tree().paused and not pm.visible, "ui_cancel cierra")
	# 3) con diálogo activo no se abre
	DialogueManager.start_dialogue(DLG)
	await get_tree().create_timer(0.3).timeout
	_chk(DialogueManager.is_active, "diálogo activo")
	await _pulsar("mapa")
	_chk(not pm.visible, "con diálogo activo el mapa no se abre")
	DialogueManager.is_active = false
	# jugador muerto / entrada bloqueada
	var j: PersonajeBase = get_tree().get_first_node_in_group("player")
	j.entrada_bloqueada = true
	_chk(not pm.puede_abrir(), "entrada_bloqueada impide abrir")
	j.entrada_bloqueada = false
	_chk(pm.puede_abrir(), "puede_abrir con jugador libre")
	# 4) a_mapa
	var off := DatosMapa.offset_de("c1_e2_sendero")
	_chk(DatosMapa.a_mapa("c1_e2_sendero", Vector2(100, 0)) == off + Vector2(100, 0), "a_mapa = offset + (100,0)")
	_chk(DatosMapa.salas().size() == 5, "JSON con 5 salas")
	print("FIN prueba_mapa: ", "FALLO" if _fallos > 0 else "OK")
	get_tree().paused = false
	get_tree().quit(1 if _fallos > 0 else 0)
