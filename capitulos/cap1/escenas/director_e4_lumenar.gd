extends DirectorEscena
## Escena 4 del Capítulo 1: llegada a Lumenar (colina con paneo, calle, tienda de ingredientes).
## Sin combate. Termina con fundido hacia la plaza (e5).

@export_file("*.tscn") var escena_siguiente := "res://capitulos/cap1/escenas/c1_e5_plaza.tscn"

var _cam_paneo: Camera2D
var _cam_jugador: Camera2D
var _tienda: Interactuable
var _luces_falladas := false

func _ready() -> void:
	super._ready()
	_polen_dorado()

## Las motas de la calle son polen dorado (2x2 px) en vez de chispas teal: luz natural, no cristal.
func _polen_dorado() -> void:
	for p in get_tree().get_nodes_in_group("corrientes_particulas"):
		if p is CPUParticles2D:
			p.texture = load("res://assets/cap1/efectos/polen_luz.png")
			p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			p.color = Color("#f5cc61")
			p.color.a = 0.75
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.0

func audio_escena() -> Dictionary:
	return {"musica": "lumenar", "ambiente": ["viento"]}

func secuencia() -> void:
	_cam_paneo = get_node_or_null("../CamaraPaneo") as Camera2D
	_tienda = get_node_or_null("../Tienda/Interactuable") as Interactuable
	if jugador == null:
		return
	if completa():
		_modo_libre()
		return
	_cam_jugador = jugador.find_child("Camera2D", true, false) as Camera2D
	# La cámara del jugador calcula sus límites un frame después de _ready.
	await get_tree().process_frame
	await get_tree().process_frame
	await _paneo_colina()
	objetivo("Baja a Lumenar y visita la tienda de ingredientes")
	if _tienda:
		await _tienda.interactuado
		objetivo_ok()
		if DialogueManager.is_active:
			await DialogueManager.dialogue_finished
	await esperar(0.6)
	if is_inside_tree():
		completar()
		ir_a(escena_siguiente)

## Sala ya completada: sin paneo ni tienda. Lumenar apagada salvo que el jefe ya esté derrotado.
func _modo_libre() -> void:
	if _tienda:
		_tienda.habilitado = false
	if EstadoJuego.flags.get("c1_jefe_derrotado", false):
		return
	for l in get_tree().get_nodes_in_group("luces_ciudad"):
		if l is CanvasItem:
			l.modulate.a = 0.04
	for r in get_tree().get_nodes_in_group("runas"):
		if r is CanvasItem:
			r.visible = false
	for c in get_tree().get_nodes_in_group("corrientes"):
		if c.has_method("apagar"):
			c.apagar(0.01)
	for a in get_tree().get_nodes_in_group("automatas"):
		if a.has_method("detener"):
			a.detener()

func _paneo_colina() -> void:
	cine(true)
	if _cam_paneo and _cam_jugador:
		var inicio: Vector2 = _cam_jugador.get_screen_center_position() - _cam_jugador.offset
		_cam_paneo.zoom = _cam_jugador.zoom
		_cam_paneo.offset = _cam_jugador.offset
		_cam_paneo.global_position = inicio
		_cam_paneo.make_current()
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_cam_paneo, "global_position", inicio + Vector2(950, -22), 4.0)
		await tw.finished
		if not is_inside_tree():
			return
		await dialogo("res://sistemas/dialogue_system/dialogues/cap1/c1_e4_colina.json")
		if not is_inside_tree():
			return
		var vuelta := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		vuelta.tween_property(_cam_paneo, "global_position", inicio, 1.4)
		await vuelta.finished
		if not is_inside_tree():
			return
		_cam_jugador.make_current()
	else:
		await dialogo("res://sistemas/dialogue_system/dialogues/cap1/c1_e4_colina.json")
	cine(false)

func _on_evento(id: String) -> void:
	match id:
		"e4_luces_parpadean":
			_fallan_luces()
		"e4_estruendo":
			_estruendo()

func _fallan_luces() -> void:
	if _luces_falladas:
		return
	_luces_falladas = true
	for c in get_tree().get_nodes_in_group("corrientes"):
		if c.has_method("apagar"):
			c.apagar(1.4)
	for p in get_tree().get_nodes_in_group("corrientes_particulas"):
		if p is CPUParticles2D:
			var tp := p.create_tween()
			tp.tween_property(p, "color", Color(0.8, 0.83, 0.88, 0.5), 1.4)
	# Runas: se apagan en secuencia de izquierda a derecha.
	var runas := get_tree().get_nodes_in_group("runas")
	runas.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	_apagar_runas(runas)
	await EfectosCine.parpadear_grupo(get_tree(), "luces_ciudad", 4, true)
	if not is_inside_tree():
		return
	for l in get_tree().get_nodes_in_group("luces_ciudad"):
		if l is CanvasItem:
			l.create_tween().tween_property(l, "modulate:a", 0.04, 0.8)

func _apagar_runas(runas: Array) -> void:
	for r in runas:
		if not is_inside_tree():
			return
		if is_instance_valid(r):
			var tw: Tween = r.create_tween()
			tw.tween_property(r, "modulate:a", 0.0, 0.4)
			tw.tween_callback(func(): if is_instance_valid(r): r.visible = false)
		await get_tree().create_timer(0.16).timeout

func _estruendo() -> void:
	for a in get_tree().get_nodes_in_group("automatas"):
		if a.has_method("detener"):
			a.detener()
	if _cam_jugador:
		EfectosCine.sacudir(_cam_jugador, 9.0, 1.4)
	Hud.destello(Color(1, 1, 1, 0.35), 0.35)
