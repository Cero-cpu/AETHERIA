extends DirectorEscena
## Escenas 5 y 6 del Capítulo 1: plaza de Lumenar (Despojados, Guardián del Velo, epílogo con Kaelen).

const D := "res://sistemas/dialogue_system/dialogues/cap1/"
const RUTA_JEFE := "res://capitulos/cap1/jefe/guardian_velo.tscn"
const RUTA_KAELEN := "res://capitulos/cap1/npcs/kaelen_silueta.tscn"
const SIGUIENTE := "res://capitulos/cap1/escenas/c1_fin.tscn"
const X_HUIDA_IZQ := -70.0
const X_HUIDA_DER := 1990.0

@onready var barrera: ColorRect = %Barrera
@onready var chispas: CPUParticles2D = %ChispasBarrera
@onready var oleada: OleadaEnemigos = %OleadaDespojados
@onready var pos_jefe: Marker2D = %PosJefe
@onready var arena_izq: Marker2D = %ArenaIzq
@onready var arena_der: Marker2D = %ArenaDer
@onready var puntos_corriente: Node2D = %PuntosCorriente
@onready var grieta: Node2D = %Grieta
@onready var habitante: Node2D = %Habitante

var _guardian: Node = null
var _plataformas: PlataformasLuz = null   ## repisas de luz natural de la pelea (fijas, por fase)
var _casa := {}            # Civil -> x de origen
var _velo: ColorRect       # fundido a negro propio
var _kaelen: Node2D
var _pedir_primer_plano := false
var _muros: Array[StaticBody2D] = []

## El suelo de la plaza usaba el tile plano antiguo (fuente 0); el resto de Lumenar usa el adoquín (fuente 2).
## Se cambia al cargar, con el mismo patrón de tablero que e4, para no tocar la escena del editor.
func _adoquinar_suelo() -> void:
	for n in get_tree().get_nodes_in_group("tilemap"):
		var capa := n as TileMapLayer
		if capa == null or capa.name != "Suelo":
			continue
		for c in capa.get_used_cells():
			var at := capa.get_cell_atlas_coords(c)
			if capa.get_cell_source_id(c) == 0 and at.x in [8, 9] and at.y in [0, 1]:
				capa.set_cell(c, 2, Vector2i(posmod(c.x + c.y, 2), 0 if c.y == 0 else 1))

func _ready() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 60
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_velo)
	add_child(capa)
	for c in get_tree().get_nodes_in_group("civiles"):
		_casa[c] = c.global_position.x
	_adoquinar_suelo()
	_muros_de_borde()
	await super._ready()

func audio_escena() -> Dictionary:
	return {"musica": "plaza", "ambiente": ["viento"]}

func secuencia() -> void:
	if hecho("epilogo"):   # capítulo ya terminado: plaza en calma al instante
		_estado_libre()
		return
	await esperar(0.8)
	if not is_inside_tree():
		return
	if hecho("jefe"):   # p. ej. app cerrada durante el epílogo
		_estado_tras_jefe()
		await _epilogo()
		return
	if not (hecho("despojados") or EstadoJuego.flags.get("e5_despojados_hechos", false)):
		await _fase_despojados()
		if not is_inside_tree():
			return
		marcar("despojados")
		EstadoJuego.flags["e5_despojados_hechos"] = true
		EstadoJuego.guardar_instantanea()
		Partida.autoguardar("e5_despojados")
	else:
		# Reintento tras morir en el jefe: sin barrera ni civiles, directo a la intro del jefe.
		_estado_tras_jefe(false)
	await _pelea_jefe()
	if not is_inside_tree():
		return
	marcar("jefe")
	EstadoJuego.flags["c1_jefe_derrotado"] = true
	EstadoJuego.guardar_instantanea()
	Partida.autoguardar("e5_jefe")
	await _epilogo()

## Plaza tras el jefe: barrera oculta, civiles huidos y (opcional) energía apagada.
func _estado_tras_jefe(energia_apagada := true) -> void:
	barrera.visible = false
	for c in _casa:
		c.visible = false
		c.global_position.x = _destino_huida(c)
	if energia_apagada:
		_apagar_energia(true)

## Capítulo ya terminado: plaza en calma, sin jefe ni Kaelen.
func _estado_libre() -> void:
	barrera.visible = false
	grieta.visible = false
	for c in _casa:
		c.visible = true
	Mundo.habilitar_punto("cp_e5_fuente", true)

# ----------------------------------------------------------------------------
# Escena 5: barrera y Despojados
# ----------------------------------------------------------------------------
func _fase_despojados() -> void:
	cine(true)
	await _romper_barrera()
	if not is_inside_tree():
		return
	oleada.iniciar()
	var enemigos := oleada.enemigos.duplicate()
	for e in enemigos:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED   # quietos durante el diálogo
	await dialogo(D + "c1_e5_despojados.json")
	if not is_inside_tree():
		return
	for e in enemigos:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_INHERIT
	cine(false)
	objetivo("Derrota a los Despojados y protege a los habitantes de Lumenar")
	await oleada.oleada_completada
	if not is_inside_tree():
		return
	objetivo_ok()

func _romper_barrera() -> void:
	var cam := _camara()
	Hud.destello(Color(0.85, 0.78, 1.0), 0.6)
	EfectosCine.sacudir(cam, 5.0, 1.0)
	chispas.restart()
	chispas.emitting = true
	var mat := barrera.material as ShaderMaterial
	var tw := create_tween()
	tw.tween_method(func(v): mat.set_shader_parameter("progreso", v), 0.0, 1.0, 1.4)
	await tw.finished
	barrera.visible = false
	await esperar(0.4)

func _destino_huida(c: Node2D) -> float:
	return X_HUIDA_IZQ if c.global_position.x < 950.0 else X_HUIDA_DER

func _civiles_huyen() -> void:
	for c in _casa:
		get_tree().create_timer(randf_range(0.0, 0.6)).timeout.connect(_huir_civil.bind(c, _destino_huida(c)))

func _huir_civil(c: Node2D, x: float) -> void:
	if not is_instance_valid(c):
		return
	c.huir(x)
	c.llego.connect(c.hide, CONNECT_ONE_SHOT)

func _civiles_vuelven() -> void:
	for c in _casa:
		c.visible = true
		get_tree().create_timer(randf_range(0.0, 0.8)).timeout.connect(c.volver.bind(_casa[c]))

# ----------------------------------------------------------------------------
# Jefe
# ----------------------------------------------------------------------------
## Contrato con el jefe (guardian_velo.tscn, agente del jefe):
##   g.configurar(jugador, puntos_corriente: Array[Vector2] (global_position de PuntosCorriente),
##                arena_izq_x: float, arena_der_x: float)  -> tras añadirlo hijo de PosJefe (posición local 0,0)
##   g.iniciar(); señales fase_cambiada(n), convergencia_lista (-> dialogo c1_e5_convergencia + g.continuar_final()), derrotado.
## El jefe gestiona su barra de HUD, las corrientes y la habilitación de habilidad_definitiva.
## Si el archivo no existe, se usa un stub (espera 2 s).
func _pelea_jefe() -> void:
	cine(true)
	var x := clampf(jugador.global_position.x, arena_izq.global_position.x + 120.0, pos_jefe.global_position.x - 300.0)
	await caminar_hasta(x)
	if not is_inside_tree():
		return
	grieta.visible = true
	grieta.modulate.a = 0.0
	grieta.scale = Vector2(0.3, 0.3)
	create_tween().set_parallel(true).tween_property(grieta, "modulate:a", 1.0, 0.6)
	await esperar(0.7)
	await dialogo(D + "c1_e5_grieta.json")
	if not is_inside_tree():
		return
	# Entrada de la Guardiana: baja en un pilar de luz y desafía (completa la primera vez, corta en reintentos)
	_emerge_guardian()
	if _guardian != null and is_instance_valid(_guardian) and _guardian.has_method("entrada"):
		var vista: bool = EstadoJuego.flags.get("e5_entrada_jefe_vista", false)
		await _guardian.call("entrada", _camara(), vista)
		EstadoJuego.flags["e5_entrada_jefe_vista"] = true
		if not is_inside_tree():
			return
	await dialogo(D + "c1_e5_grieta_2.json")
	if not is_inside_tree():
		return
	# Golpe: Vespera sale despedida
	cine(false)
	jugador.velocity = Vector2(-500, -250)
	EfectosCine.sacudir(_camara(), 6.0, 0.6)
	_activar_arena(true)
	await esperar(0.9)
	if not is_inside_tree():
		return
	if _guardian != null and is_instance_valid(_guardian):
		if _guardian.has_signal("convergencia_lista"):
			_guardian.connect("convergencia_lista", _on_convergencia)
		_guardian.call("iniciar")
		await _guardian.derrotado
	else:
		await esperar(2.0)   # stub: el jefe aún no existe
	if not is_inside_tree():
		return
	_activar_arena(false)
	if is_instance_valid(_plataformas):
		_plataformas.limpiar()
	Audio.musica("victoria", 0.4)
	get_tree().create_timer(12.0).timeout.connect(func():
		if Audio.musica_actual() == "victoria":
			Audio.musica("plaza", 3.0))
	Hud.ocultar_jefe()
	grieta.visible = false
	# la lluvia de runas ya cayó: liberar el nodo del jefe tras unos segundos
	var jefe_ref := _guardian
	_guardian = null
	if jefe_ref != null and is_instance_valid(jefe_ref):
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(jefe_ref):
				jefe_ref.queue_free())

func _emerge_guardian() -> void:
	Audio.sfx("jefe_rugido")
	_apagar_energia(true)
	EfectosCine.sacudir(_camara(), 4.0, 1.5)
	create_tween().tween_property(grieta, "scale", Vector2(1.6, 1.6), 1.2)
	if not ResourceLoader.exists(RUTA_JEFE):
		return
	_guardian = (load(RUTA_JEFE) as PackedScene).instantiate()
	pos_jefe.add_child(_guardian)
	var pts: Array[Vector2] = []
	for m in puntos_corriente.get_children():
		pts.append((m as Node2D).global_position)
	if _guardian.has_method("configurar"):
		_guardian.call("configurar", jugador, pts, arena_izq.global_position.x, arena_der.global_position.x)
	# Plataformas de luz: nacen con la fase 1 y se acumulan con cada fase
	if is_instance_valid(_plataformas):
		_plataformas.queue_free()
	_plataformas = PlataformasLuz.new()
	add_child(_plataformas)
	_plataformas.activar_fase(1)
	if _guardian.has_signal("fase_cambiada"):
		_guardian.connect("fase_cambiada", _plataformas.activar_fase)
	if _guardian.has_method("entrada"):
		return   # su propia entrada cinemática se encarga de aparecer
	if _guardian is CanvasItem:
		var g := _guardian as CanvasItem
		g.modulate.a = 0.0
		create_tween().tween_property(g, "modulate:a", 1.0, 1.5)
	if _guardian is Node2D:
		var n2 := _guardian as Node2D
		var s0 := n2.scale
		n2.scale = s0 * 0.3
		create_tween().tween_property(n2, "scale", s0, 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_convergencia() -> void:
	await dialogo(D + "c1_e5_convergencia.json")
	if _guardian != null and is_instance_valid(_guardian):
		_guardian.call("continuar_final")

## Muros invisibles permanentes en los extremos del suelo: sin ellos el personaje se cae por el borde.
func _muros_de_borde() -> void:
	var suelo := get_node_or_null("../tilemaplayers/Suelo") as TileMapLayer
	if suelo == null:
		return
	var rect := suelo.get_used_rect()
	var tam := float(suelo.tile_set.tile_size.x) if suelo.tile_set else 16.0
	for x in [rect.position.x * tam - 8.0, rect.end.x * tam + 8.0]:
		var b := StaticBody2D.new()
		b.name = "MuroBorde"
		b.collision_layer = 1
		b.collision_mask = 0
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(16, 900)
		cs.shape = r
		b.add_child(cs)
		b.position = Vector2(x, -300)
		suelo.get_parent().get_parent().add_child.call_deferred(b)

## Muros invisibles y límites de cámara de la arena.
func _activar_arena(activa: bool) -> void:
	var cam := _camara()
	if activa:
		for x in [arena_izq.global_position.x - 8.0, arena_der.global_position.x + 8.0]:
			var b := StaticBody2D.new()
			b.collision_layer = 1
			b.collision_mask = 0
			var cs := CollisionShape2D.new()
			var r := RectangleShape2D.new()
			r.size = Vector2(16, 900)
			cs.shape = r
			b.add_child(cs)
			b.position = Vector2(x, -300)
			add_child(b)
			_muros.append(b)
		if cam:
			cam.limit_left = int(arena_izq.global_position.x)
			cam.limit_right = int(arena_der.global_position.x)
	else:
		for b in _muros:
			b.queue_free()
		_muros.clear()
		if cam and cam.has_method("setup_fixed_limits"):
			cam.call("setup_fixed_limits")
			_fijar_limites(cam)

# ----------------------------------------------------------------------------
# Escena 6: epílogo
# ----------------------------------------------------------------------------
func _epilogo() -> void:
	cine(true)
	await dialogo(D + "c1_e5_tras_jefe.json")   # evento e5_marca_muneca
	if not is_inside_tree():
		return
	await _fundido(1.0, 0.8)
	_apagar_energia(false)
	jugador.global_position = Vector2(860, -2)
	jugador.velocity = Vector2.ZERO
	var cam := _camara()
	if cam:
		cam.reset_smoothing()
	_civiles_vuelven()
	habitante.global_position.x = 780.0
	await _fundido(0.0, 0.8)
	await esperar(1.0)
	await dialogo(D + "c1_e6_habitante.json")
	if not is_inside_tree():
		return
	# Kaelen entra por la derecha
	_kaelen = (load(RUTA_KAELEN) as PackedScene).instantiate()
	_kaelen.scale = Vector2(1.0, 1.0)
	add_child(_kaelen)
	_kaelen.global_position = Vector2(1330, 0)
	_kaelen.z_index = 4
	await _kaelen.caminar_a(1140.0, 2.2).finished
	await caminar_hasta(jugador.global_position.x + 8.0)   # Vespera se gira hacia ella
	await dialogo(D + "c1_e6_kaelen.json")   # e6_kaelen_avanza, e6_primer_plano_puno
	if not is_inside_tree():
		return
	if _pedir_primer_plano:
		await _primer_plano_puno()
	await _fundido(1.0, 1.2)
	if is_inside_tree():
		marcar("epilogo")
		completar()
		SceneManager.change_scene(SIGUIENTE, "")   # c1_fin no tiene SpawnPoint

func _primer_plano_puno() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.01, 0.06, 1.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(fondo)
	var vp := get_viewport().get_visible_rect().size
	var k := (load(RUTA_KAELEN) as PackedScene).instantiate() as Node2D
	k.scale = Vector2.ONE * (minf(vp.x, vp.y) / 24.0)
	capa.add_child(k)
	k.position = vp * 0.5 - (k.get_node("Puno") as Node2D).position * k.scale.x
	var luz := k.get_node_or_null("Puno/Luz")
	if luz:
		luz.visible = false   # la PointLight2D no hace falta en el overlay
	# viñeta
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 1)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	tex.gradient = g
	var vig := TextureRect.new()
	vig.texture = tex
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(vig)
	fondo.modulate.a = 0.0
	k.modulate.a = 0.0
	vig.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(fondo, "modulate:a", 1.0, 0.5)
	t.tween_property(k, "modulate:a", 1.0, 0.5)
	t.tween_property(vig, "modulate:a", 1.0, 0.5)
	await t.finished
	await esperar(2.6)

# ----------------------------------------------------------------------------
# Eventos de diálogo
# ----------------------------------------------------------------------------
func _on_evento(id: String) -> void:
	match id:
		"e5_civiles_huyen":
			_civiles_huyen()
		"e5_sello_cadenas":
			var objetivo_e: Node2D = null
			for e in oleada.enemigos:
				if is_instance_valid(e):
					objetivo_e = e
					break
			if objetivo_e:
				SelloAstral.invocar_en(objetivo_e.global_position, true)
		"e5_emerge_guardian":
			_emerge_guardian()
		"e5_marca_muneca":
			_brillo_muneca()
		"e6_kaelen_avanza":
			if _kaelen:
				_kaelen.caminar_a(_kaelen.global_position.x - 36.0, 1.4)
		"e6_primer_plano_puno":
			_pedir_primer_plano = true

func _apagar_energia(apagar: bool) -> void:
	var color := Color(0.28, 0.28, 0.4, 1.0) if apagar else Color.WHITE
	var dur := 1.2 if apagar else 3.0
	for grupo in ["fuentes", "runas", "luces_ciudad"]:
		for n in get_tree().get_nodes_in_group(grupo):
			if n is CanvasItem:
				create_tween().tween_property(n, "modulate", color, dur)

func _brillo_muneca() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	tex.gradient = g
	var s := Sprite2D.new()
	s.texture = tex
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.modulate = Color(0.7, 0.72, 0.78, 0.0)
	s.scale = Vector2(0.12, 0.12)
	s.position = Vector2(8, -14)
	s.z_index = 10
	jugador.add_child(s)
	var t := create_tween()
	t.tween_property(s, "modulate:a", 0.9, 0.35)
	t.tween_property(s, "modulate:a", 0.2, 0.35)
	t.tween_property(s, "modulate:a", 0.8, 0.3)
	t.tween_property(s, "modulate:a", 0.0, 0.6)
	t.tween_callback(s.queue_free)

# ----------------------------------------------------------------------------
# Utilidades
# ----------------------------------------------------------------------------
func _camara() -> Camera2D:
	if jugador == null:
		return null
	return jugador.find_child("Camera2D", true, false) as Camera2D

func _fundido(alfa: float, dur: float) -> void:
	var t := create_tween()
	t.tween_property(_velo, "color:a", alfa, dur)
	await t.finished
