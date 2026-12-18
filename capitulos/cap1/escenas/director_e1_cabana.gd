extends DirectorEscena
## Escena 1 del Capítulo 1: la cabaña de Vespera.
## Negro + V.O. -> fundido -> revisar provisiones (5 interactuables) -> puerta -> e2.

const DLG := "res://sistemas/dialogue_system/dialogues/cap1/"
const SIGUIENTE := "res://capitulos/cap1/escenas/c1_e2_sendero.tscn"
const NECESARIOS := ["frasco1", "frasco2", "recipiente", "silla", "lista"]
## Px de suelo que enseña la cámara por debajo de los pies (el resto del piso queda fuera de pantalla).
const SUELO_VISIBLE_PX := 30

signal progreso

var _vistos := {}
var _listo := false
var _saliendo := false
var _aviso_activo := false
var _tween_silla: Tween

@onready var _escena: Node = get_parent()
var _negro: ColorRect
@onready var _interactuables: Node = _escena.get_node("Interactuables")
@onready var _asiento: Marker2D = _escena.get_node("Interactuables/SillaInteractuable/Asiento")
@onready var _puerta: Area2D = _escena.get_node("Salida/PuertaSalida")
@onready var _aviso: Area2D = _escena.get_node("Salida/AvisoPuerta")
@onready var _bloqueo: StaticBody2D = _escena.get_node("Salida/BloqueoSalida")
@onready var _retroceso: Marker2D = _escena.get_node("Salida/RetrocesoPuerta")

func _init() -> void:
	anunciar_zona = false    # la cabaña abre con la tarjeta de capítulo
	encerrar_camara = true   # interior: no se ve nada fuera de las paredes y el techo

## El límite superior de la cámara es el techo (capa "Techo"), no la fila de tiles sueltos que haya encima:
## si no, al saltar se ve una franja de vacío sobre el tejado.
func _fijar_limites(cam: Camera2D) -> void:
	super(cam)
	var techo := get_node_or_null("%Techo") as TileMapLayer
	if techo == null:
		techo = get_tree().root.find_child("Techo", true, false) as TileMapLayer
	if techo != null and not techo.get_used_cells().is_empty():
		cam.limit_top = int(techo.get_used_rect().position.y * techo.tile_set.tile_size.y)
	cam.limit_bottom = SUELO_VISIBLE_PX   # solo se ve una franja de suelo: más escena y menos piso

## El negro del arranque vive en la escena (CapaNegro/Negro); si se borró, se crea aquí.
func _obtener_negro() -> ColorRect:
	var existente := _escena.get_node_or_null("CapaNegro/Negro") as ColorRect
	if existente != null:
		return existente
	var capa := _escena.get_node_or_null("CapaNegro") as CanvasLayer
	if capa == null:
		capa = CanvasLayer.new()
		capa.name = "CapaNegro"
		capa.layer = 5
		_escena.add_child(capa)
	var negro := ColorRect.new()
	negro.name = "Negro"
	negro.color = Color.BLACK
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(negro)
	return negro

func _ready() -> void:
	_negro = _obtener_negro()
	# El reinicio de progreso vive ahora en Partida.nueva_partida() (el menú), no al entrar aquí.
	_negro.color.a = 0.0 if completa() else 1.0
	for it in _interactuables.get_children():
		if it.has_signal("interactuado"):
			it.interactuado.connect(_on_interactuado)
	_aviso.body_entered.connect(_on_aviso)
	DialogueManager.dialogue_finished.connect(_on_dialogo_terminado)
	super._ready()

func _exit_tree() -> void:
	super._exit_tree()
	if DialogueManager.dialogue_finished.is_connected(_on_dialogo_terminado):
		DialogueManager.dialogue_finished.disconnect(_on_dialogo_terminado)

func audio_escena() -> Dictionary:
	return {"musica": "cabana", "ambiente": ["fuego", "caldero", "grillos"], "superficie": "madera"}

func secuencia() -> void:
	if completa():
		_modo_libre()
		return
	cine(true)
	await esperar(0.8)
	if not is_inside_tree(): return
	await dialogo(DLG + "c1_e1_vo.json")
	if not is_inside_tree(): return
	await TituloCine.capitulo(1, "El despertar del Velo").terminado   # tarjeta de capítulo sobre el negro
	if not is_inside_tree(): return
	var t := create_tween()
	t.tween_property(_negro, "color:a", 0.0, 1.8)
	await t.finished
	if not is_inside_tree(): return
	cine(false)
	objetivo("Revisa tus provisiones")
	await esperar(0.6)
	Hud.mostrar_indicacion("A/D moverte · E interactuar", "Acércate a un objeto y toca el botón", "interactuar")
	while not _todo_visto():
		await progreso
		if not is_inside_tree(): return
	Hud.ocultar_indicacion()
	objetivo_ok()
	await esperar(1.6)
	if not is_inside_tree(): return
	objetivo("Sal hacia Lumenar")
	_habilitar_puerta()
	completar()
	Mundo.habilitar_punto("cp_cabana", true)

## Sala ya completada: sin intro ni objetivo; la puerta abierta y el punto de descanso activo.
func _modo_libre() -> void:
	_habilitar_puerta()
	Mundo.habilitar_punto("cp_cabana", true)

func _todo_visto() -> bool:
	for id in NECESARIOS:
		if not _vistos.has(id):
			return false
	return true

func _on_interactuado(id: String) -> void:
	_vistos[id] = true
	if DialogueManager.is_active:
		await DialogueManager.dialogue_finished
	if not is_inside_tree(): return
	progreso.emit()

func _on_dialogo_terminado() -> void:
	if _tween_silla and _tween_silla.is_valid():
		_tween_silla.kill()

func _on_evento(id: String) -> void:
	if id == "e1_sentarse":
		_sentarse()

func _sentarse() -> void:
	if jugador == null:
		return
	jugador.direccion_forzada = 0.0
	_tween_silla = create_tween()
	_tween_silla.tween_property(jugador, "global_position:x", _asiento.global_position.x, 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _habilitar_puerta() -> void:
	_listo = true
	_bloqueo.get_node("CollisionShape2D").set_deferred("disabled", true)
	_puerta.body_entered.connect(_on_puerta)
	_puerta.set_deferred("monitoring", true)

func _on_aviso(body: Node2D) -> void:
	if _listo or _aviso_activo or not body.is_in_group("player") or DialogueManager.is_active:
		return
	_aviso_activo = true
	await dialogo(DLG + "c1_e1_puerta_pronto.json")
	if not is_inside_tree(): return
	await caminar_hasta(_retroceso.global_position.x)
	_aviso_activo = false

func _on_puerta(body: Node2D) -> void:
	if _saliendo or not _listo or not body.is_in_group("player"):
		return
	_saliendo = true
	Audio.sfx("puerta_abrir")
	if ResourceLoader.exists(SIGUIENTE):
		ir_a(SIGUIENTE)
	else:
		push_warning("c1_e1: %s aún no existe; fin de la escena." % SIGUIENTE)
		print("E1_SALIDA_SIN_DESTINO")
