class_name GuardianVelo
extends Node2D
## Jefe final del Capítulo 1: el Guardián del Velo.
## Fase 1 Supervivencia (invulnerable, ataques con aviso) -> Fase 2 Debilitamiento
## (3 puntos vulnerables que se exponen con aplicar_stun) -> Fase 3 Convergencia Etérea
## (4 corrientes mágicas, habilita la definitiva y secuencia final).
##
## Uso (director):  jefe.configurar(jugador, puntos_corriente, izq_x, der_x); jefe.iniciar()
## Esperar `derrotado`. El nodo debe estar sobre el suelo (origen = pies del jefe).

signal fase_cambiada(n: int)
signal derrotado
signal convergencia_lista ## justo antes de la secuencia final

@export var vida_por_punto := 60.0
@export var esperar_dialogo_final := true ## si es true espera a que alguien llame continuar_final()
@export var nombre_jefe := "Guardián del Velo"
@export var dano_onda := 12.0
@export var dano_fragmento := 12.0
@export var dano_barrido := 14.0
@export var dano_orbe := 12.0
@export var escala_jefe := 0.185 ## alto del jefe ≈ 130 px (lo mismo que el hurtbox)

const ESC_ONDA := preload("res://capitulos/cap1/jefe/onda_suelo.tscn")
const ESC_FRAGMENTO := preload("res://capitulos/cap1/jefe/fragmento_caida.tscn")
const ESC_BARRIDO := preload("res://capitulos/cap1/jefe/barrido.tscn")
const ESC_ORBE := preload("res://capitulos/cap1/jefe/orbe_luz.tscn")
const ESC_PUNTO := preload("res://capitulos/cap1/jefe/punto_vulnerable.tscn")
const ESC_CORRIENTE := preload("res://capitulos/cap1/jefe/corriente_magica.tscn")
const SHADER := preload("res://capitulos/cap1/jefe/capas_velo.gdshader")

const PLATA := Color("#C9D3E0")
const VIOLETA := Color("#8C6BE0")
const INDIGO := Color("#2A1B6A")
const LAVANDA := Color("#CDBBFF")

const FRAMES_IDLE := [10, 11, 12, 13, 14, 15, 16, 17, 16, 15, 14, 13, 12, 11]
const FRAMES_BRAZO := [20, 21, 22, 23, 24, 25, 26]
const CENTRO_Y := -75.0 ## centro visual del cuerpo respecto a los pies
const OFFSETS_PUNTOS := [Vector2(34, -30), Vector2(34, -75), Vector2(34, -120)] ## corazones en columna, misma x y separación 45 px
## Sprite animado: hojas de «Angel boss» (assets/cap1/jefe/angel, frames de 256 con los pies en y=240).
## ESC_ANGEL deja a la jefa a la misma altura en pantalla que el diseño anterior (≈130 px).
## Forma 1 (con guadaña): idle, alzar, golpe_suelo, barrido, herida.
## Transición: pierde (cae de rodillas, suelta el arma y se levanta) -> despertar.
## Forma 2 (magia, sin arma): idle2, magia, golpe2, derrota.
const ESC_ANGEL := 1.0 / 0.3 * 0.956
const PIES_ANGEL := 112.0 ## px del centro del frame (128) a los pies (240)
## Animaciones de ataque: [frame donde se sostiene la carga, frame del impacto]. Tras el impacto siguen
## hasta el final (la recuperación está dibujada) y vuelven solas al idle de su forma.
const ANIM_ATAQUE := {"alzar": [8, 8], "golpe_suelo": [5, 7], "barrido": [8, 12], "magia": [6, 7]}

@onready var _cuerpo: Node2D = $Cuerpo
@onready var _aura: Sprite2D = $Cuerpo/Aura
@onready var _capa2: Sprite2D = $Cuerpo/CapaFondo2
@onready var _capa1: Sprite2D = $Cuerpo/CapaFondo1
@onready var _nucleo: Sprite2D = $Cuerpo/Nucleo
@onready var _astillas: Node2D = $Cuerpo/Astillas
@onready var _runas1: GPUParticles2D = $Runas1
@onready var _runas2: GPUParticles2D = $Runas2
@onready var _lluvia: GPUParticles2D = $Lluvia
@onready var _overlay: Node2D = $Overlay
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _puntos: Node2D = $Puntos
@onready var _ataques: Node2D = $Ataques
@onready var _sprite: AnimatedSprite2D = get_node_or_null("Cuerpo/AnimatedSprite2D")

var jugador: PersonajeBase
var puntos_corriente: Array[Vector2] = []
var arena_izq := -300.0
var arena_der := 300.0
var fase := 0
var activo := false

var _suelo_y := 0.0
var _gen := 0
var _t := 0.0
var _anim_t := 0.0
var _frame_idx := 0
var _modo_brazo := false
var _lado := -1.0 ## hacia dónde está el jugador (-1 izq)
var _lado_suave := -1.0
var _vivos: Array[PuntoVulnerable] = []
var _vida_total := 0.0
var _corrientes_base := 0
var _corrientes := 0
var _final_listo := false
var _continuar_pedido := false
var _mats: Array[ShaderMaterial] = []
var _mat_nucleo: ShaderMaterial
var _shards: Array = []
var _barrera := 0.0 ## 0..1 progreso de la barrera
var _energia := 0.0
var _desintegrando := false
var _anim_meta := -1 ## frame de la animación de ataque en el que se detiene
var _anim_atk := "alzar" ## animación del ataque en curso
var _forma := 1 ## 1 = con guadaña, 2 = magia (tras perder la fase 1)
var _frame_normal := -1 ## al llegar a este frame la animación vuelve a su velocidad normal
var _aura_k := 1.0 ## multiplica la opacidad del aura (la entrada la enciende de 0 a 1)
signal _continuar_final_sig

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preparar_sprites()
	_crear_astillas()
	_preparar_animado()
	_preparar_particulas()
	_overlay.draw.connect(_dibujar_overlay)
	_hurtbox.area_entered.connect(_on_hurtbox_area)
	_aplicar_frame()

# ---------------------------------------------------------------- API ----
func configurar(p_jugador: PersonajeBase, p_puntos_corriente: Array[Vector2], p_arena_izq_x: float, p_arena_der_x: float) -> void:
	jugador = p_jugador
	puntos_corriente = p_puntos_corriente.duplicate()
	arena_izq = p_arena_izq_x
	arena_der = p_arena_der_x
	_suelo_y = global_position.y
	if jugador and not jugador.personaje_murio.is_connected(_on_jugador_murio):
		jugador.personaje_murio.connect(_on_jugador_murio)

func iniciar() -> void:
	if activo:
		return
	activo = true
	_suelo_y = _buscar_suelo()
	_vida_total = vida_por_punto * OFFSETS_PUNTOS.size()
	Hud.mostrar_jefe(nombre_jefe, _vida_total, _vida_total)
	Audio.musica("jefe", 1.0)
	_entrar_fase(1)
	await _fase_1()

## El director llama esto tras su diálogo c1_e5_convergencia (si esperar_dialogo_final).
## Entrada cinemática: baja del cielo en un pilar de luz con el aura encendiéndose, aterriza y lanza el gesto
## de desafío (alza la alabarda y ruge). `cam_jugador` vuelve a ser la cámara activa al terminar.
## `corta` (reintentos): aparece ya en el suelo y solo hace un desafío breve.
func entrada(cam_jugador: Camera2D, corta := false) -> void:
	var cam := _camara_cine(cam_jugador)
	_aura_k = 0.0
	if _sprite:
		_sprite.modulate.a = 0.0
	var pilar := _pilar_luz()
	if corta:
		var tw0 := create_tween().set_parallel(true)
		tw0.tween_property(pilar, "modulate:a", 1.0, 0.25)
		tw0.tween_property(_sprite, "modulate:a", 1.0, 0.35)
		tw0.tween_property(self, "_aura_k", 1.0, 0.5)
		if cam:
			tw0.tween_property(cam, "global_position", global_position + Vector2(0, CENTRO_Y), 0.5).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(0.35, false).timeout
		create_tween().tween_property(pilar, "modulate:a", 0.0, 0.4)
		await _gesto_desafio(0.45, 0.5)
	else:
		# 1) la cámara deja a Vespera y busca la grieta; el pilar de luz cae del cielo
		if cam:
			var tc := create_tween().set_parallel(true)
			var foco := global_position + Vector2(0, CENTRO_Y - 10.0)
			tc.tween_property(cam, "global_position", foco, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tc.tween_property(cam, "zoom", cam.zoom * 1.25, 3.2).set_trans(Tween.TRANS_SINE)
		var tp := create_tween()
		tp.tween_property(pilar, "modulate:a", 1.0, 0.7)
		Audio.sfx("hechizo_impacto", -8.0)
		_energia_pulso(0.6)
		await get_tree().create_timer(0.8, false).timeout
		# 2) desciende dentro del pilar mientras el aura se enciende
		var alto := 190.0
		_cuerpo.position.y = -alto
		var td := create_tween().set_parallel(true)
		td.tween_property(_cuerpo, "position:y", 0.0, 1.8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		td.tween_property(_sprite, "modulate:a", 1.0, 0.9)
		td.tween_property(self, "_aura_k", 1.0, 1.6)
		await get_tree().create_timer(1.5, false).timeout
		# 3) aterriza: polvo de luz, temblor y su nombre
		Audio.sfx("jefe_impacto", -4.0)
		_sacudir(5.0, 0.4)
		_flash(0.5)
		_chispas_inmune(global_position + Vector2(-14, -4))
		_chispas_inmune(global_position + Vector2(14, -4))
		create_tween().tween_property(pilar, "modulate:a", 0.0, 0.8)
		TituloCine.zona(nombre_jefe)
		await get_tree().create_timer(0.7, false).timeout
		# 4) gesto de desafío
		await _gesto_desafio(0.9, 1.1)
	pilar.queue_free()
	# la cámara vuelve con Vespera
	if cam:
		var destino := cam_jugador.get_screen_center_position() if cam_jugador else cam.global_position
		var tv := create_tween().set_parallel(true)
		tv.tween_property(cam, "global_position", destino, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tv.tween_property(cam, "zoom", cam_jugador.zoom if cam_jugador else cam.zoom, 0.6)
		await tv.finished
		if cam_jugador and is_instance_valid(cam_jugador):
			cam_jugador.make_current()
		cam.queue_free()
	_aura_k = 1.0

## Alza la guadaña (alzar), ruge con el aura estallando y vuelve al reposo.
func _gesto_desafio(subida: float, sostener: float) -> void:
	_cargar(subida, "alzar")
	await get_tree().create_timer(subida, false).timeout
	Audio.sfx("jefe_rugido")
	_flash(0.9)
	_sacudir(6.0, sostener)
	_energia_pulso(1.2)
	var s0 := _aura.scale
	var ta := create_tween()
	ta.tween_property(_aura, "scale", s0 * 1.7, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ta.tween_property(_aura, "scale", s0, sostener).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(sostener, false).timeout
	_soltar(0.5)
	await get_tree().create_timer(0.5, false).timeout

## Cámara propia para la cinemática: arranca donde mira la del jugador y con sus límites.
func _camara_cine(cam_jugador: Camera2D) -> Camera2D:
	if cam_jugador == null or not is_instance_valid(cam_jugador):
		return null
	var cam := Camera2D.new()
	cam.name = "CamaraEntrada"
	get_parent().add_child(cam)
	cam.global_position = cam_jugador.get_screen_center_position()
	cam.zoom = cam_jugador.zoom
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		cam.set_limit(lado, cam_jugador.get_limit(lado))
	cam.make_current()
	return cam

## Columna de luz lavanda que cae del cielo sobre ella (aditiva, se desvanece hacia arriba).
func _pilar_luz() -> Polygon2D:
	var p := Polygon2D.new()
	var ancho := 34.0
	var alto := 420.0
	p.polygon = PackedVector2Array([Vector2(-ancho, -alto), Vector2(ancho, -alto), Vector2(ancho * 0.7, 0), Vector2(-ancho * 0.7, 0)])
	var arriba := Color(LAVANDA, 0.0)
	var abajo := Color(LAVANDA, 0.55)
	p.vertex_colors = PackedColorArray([arriba, arriba, abajo, abajo])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.modulate.a = 0.0
	p.z_index = -1
	add_child(p)
	return p

func continuar_final() -> void:
	_continuar_pedido = true
	_continuar_final_sig.emit()

# ------------------------------------------------------------ visual -----
func _preparar_sprites() -> void:
	var tex := _nucleo.texture
	var params := [
		[_nucleo, Color("#12093A"), Color("#6B4FC0"), 1.0, 0.12, 2.0],
		[_capa1, Color("#0B0626"), Color("#4A36A0"), 0.30, 0.25, 4.0],
		[_capa2, Color("#1B1250"), Color("#9B86E8"), 0.16, 0.3, 6.0],
	]
	for p in params:
		var s: Sprite2D = p[0]
		s.texture = tex
		s.hframes = 10
		s.vframes = 10
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("c_sombra", p[1])
		m.set_shader_parameter("c_violeta", p[2])
		m.set_shader_parameter("alfa_capa", p[3])
		m.set_shader_parameter("glitch", p[4])
		m.set_shader_parameter("aberracion_px", p[5])
		m.set_shader_parameter("desintegrar", 0.0)
		m.set_shader_parameter("destello", 0.0)
		m.set_shader_parameter("energia", 0.0)
		s.material = m
		_mats.append(m)
	_mat_nucleo = _mats[0]
	_capa1.scale = Vector2(3.35, 3.35)
	_capa2.scale = Vector2(3.8, 3.8)
	var mat_aura := CanvasItemMaterial.new()
	mat_aura.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_aura.material = mat_aura
	_aura.modulate = Color(0.85, 0.8, 0.9, 0.55)   # halo perla, como ella
	_aura.scale = Vector2(4.2, 4.2)
	_aura.position = Vector2(0, CENTRO_Y)

## Diseño nuevo: oculta el golem viejo (capas y astillas) y deja el AnimatedSprite2D como cuerpo del jefe.
func _preparar_animado() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	for n in [_nucleo, _capa1, _capa2, _astillas]:
		n.visible = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.animation_changed.connect(_ajustar_sprite)
	_sprite.animation_finished.connect(_on_anim_terminada)
	_sprite.frame_changed.connect(_on_frame_cambiado)
	_sprite.play("idle")
	_ajustar_sprite()

func _ajustar_sprite() -> void:
	var k: float = escala_jefe * ESC_ANGEL
	_sprite.scale = Vector2(k, k)
	_sprite.position = Vector2(0.0, -PIES_ANGEL * k)   # pies en el origen

func _idle() -> String:
	return "idle2" if _forma == 2 else "idle"

func _on_anim_terminada() -> void:
	if _sprite.animation in [&"derrota", &"pierde", &"despertar"]:
		return   # derrota se queda arrodillada; la transformación la encadena _transformar()
	if String(_sprite.animation) != _idle():
		_sprite.play(_idle())

func _on_frame_cambiado() -> void:
	if String(_sprite.animation) != _anim_atk:
		return
	if _anim_meta >= 0 and _sprite.get_playing_speed() > 0.0 and _sprite.frame >= _anim_meta:
		_sprite.frame = _anim_meta
		_sprite.pause()
	elif _frame_normal >= 0 and _sprite.frame >= _frame_normal:
		_frame_normal = -1
		_sprite.play(_anim_atk)   # misma animación: sigue desde este frame a velocidad normal

## Reproduce una animación simple (herida, derrota) y vuelve sola a idle; usa `respaldo` si no existe.
func _animar(anim: String, respaldo := "") -> void:
	if _sprite == null:
		return
	if not _sprite.sprite_frames.has_animation(anim):
		anim = respaldo
	if anim == "" or not _sprite.sprite_frames.has_animation(anim):
		return
	_anim_meta = -1
	_frame_normal = -1
	_sprite.play(anim)

## Carga: lleva la animación de ataque `anim` hasta su frame de carga en `dur` segundos y la mantiene ahí.
func _cargar(dur: float, anim := "") -> void:
	if _sprite == null:
		return
	if anim == "" or not _sprite.sprite_frames.has_animation(anim):
		anim = "magia" if _forma == 2 else "alzar"
	_anim_atk = anim
	var pico: int = ANIM_ATAQUE[anim][0]
	_sprite.stop()
	_anim_meta = pico
	_frame_normal = -1
	_sprite.play(anim, (maxi(pico, 1) / _fps(anim)) / maxf(dur, 0.05))

## Golpe: llega al frame de impacto en `dur` segundos y sigue sola hasta el final a velocidad normal
## (la recuperación ya está dibujada); luego vuelve al idle de su forma.
func _golpe(dur: float) -> void:
	if _sprite == null or String(_sprite.animation) != _anim_atk:
		return
	var golpe: int = ANIM_ATAQUE[_anim_atk][1]
	_anim_meta = -1
	_frame_normal = golpe
	_sprite.play(_anim_atk, (maxi(golpe - _sprite.frame, 1) / _fps(_anim_atk)) / maxf(dur, 0.05))

## Vuelve a la pose de reposo: la animación termina hacia delante (alzar baja la guadaña).
func _soltar(_dur: float) -> void:
	if _sprite == null or String(_sprite.animation) != _anim_atk:
		return
	_anim_meta = -1
	if not _sprite.is_playing() or _frame_normal >= 0:
		_frame_normal = -1
		_sprite.play(_anim_atk)

func _fps(anim: String) -> float:
	return maxf(_sprite.sprite_frames.get_animation_speed(anim), 1.0)

func _aplicar_frame() -> void:
	var f: int = FRAMES_BRAZO[mini(_frame_idx, FRAMES_BRAZO.size() - 1)] if _modo_brazo else FRAMES_IDLE[_frame_idx % FRAMES_IDLE.size()]
	var marco := Vector4((f % 10) * 0.1, (f / 10) * 0.1, 0.1, 0.1)
	for s in [_nucleo, _capa1, _capa2]:
		s.frame = f
		s.flip_h = _lado_suave < 0.0
		(s.material as ShaderMaterial).set_shader_parameter("marco", marco)
	if _sprite:
		_sprite.flip_h = _lado_suave < 0.0   # el dibujo mira a la derecha

func _crear_astillas() -> void:
	var cols := [PLATA, VIOLETA, LAVANDA, Color("#4A36A0"), PLATA]
	for i in 12:
		var p := Polygon2D.new()
		var n := randi_range(3, 5)
		var pts := PackedVector2Array()
		var r := randf_range(4.0, 9.0)
		for k in n:
			var a := TAU * k / n + randf_range(-0.3, 0.3)
			pts.append(Vector2.from_angle(a) * r * randf_range(0.6, 1.2) * Vector2(0.7, 1.4).rotated(0.0).length() * 0.8)
		p.polygon = pts
		var c: Color = cols[i % cols.size()]
		p.color = Color(c.r, c.g, c.b, randf_range(0.55, 0.9))
		p.antialiased = false
		p.z_index = 1 if i % 3 != 0 else -1
		_astillas.add_child(p)
		_shards.append({
			"n": p, "a": randf() * TAU, "rx": randf_range(70.0, 125.0), "ry": randf_range(45.0, 95.0),
			"v": randf_range(0.5, 1.2) * (1.0 if i % 2 == 0 else -1.0), "rot": randf_range(-3.0, 3.0), "ph": randf() * TAU,
		})

func _preparar_particulas() -> void:
	var runas := [
		load("res://assets/cap1/efectos/runas/runa_1_blanca.png"),
		load("res://assets/cap1/efectos/runas/runa_4_blanca.png"),
	]
	var emisores := [_runas1, _runas2]
	for i in 2:
		var e: GPUParticles2D = emisores[i]
		e.texture = runas[i]
		e.amount = 22
		e.lifetime = 3.4
		e.position = Vector2(0, CENTRO_Y)
		e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		e.process_material = _material_runas(false)
		e.z_index = 2
	_lluvia.texture = runas[0]
	_lluvia.amount = 70
	_lluvia.lifetime = 2.6
	_lluvia.one_shot = true
	_lluvia.emitting = false
	_lluvia.explosiveness = 0.85
	_lluvia.position = Vector2(0, CENTRO_Y)
	_lluvia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lluvia.process_material = _material_runas(true)
	_lluvia.z_index = 4

func _material_runas(lluvia: bool) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 95.0 if lluvia else 85.0
	m.direction = Vector3(0, -1, 0) if not lluvia else Vector3(0, -1, 0)
	m.spread = 180.0 if lluvia else 70.0
	m.initial_velocity_min = 25.0 if lluvia else 6.0
	m.initial_velocity_max = 90.0 if lluvia else 22.0
	m.gravity = Vector3(0, 70.0, 0) if lluvia else Vector3(0, -6.0, 0)
	m.scale_min = 0.10
	m.scale_max = 0.2
	m.angle_min = -30.0
	m.angle_max = 30.0
	m.angular_velocity_min = -40.0
	m.angular_velocity_max = 40.0
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95), Color(0.96, 0.93, 0.98, 0.7), Color(0.9, 0.86, 0.94, 0.0)])   # runas blancas como la jefa
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.65, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	return m

func _process(delta: float) -> void:
	_t += delta
	# orientación hacia el jugador
	if jugador and is_instance_valid(jugador) and not _desintegrando:
		var dx := jugador.global_position.x - global_position.x
		if absf(dx) > 24.0:
			_lado = signf(dx)
	_lado_suave = _lado if absf(_lado_suave - _lado) < 0.01 else lerpf(_lado_suave, _lado, clampf(delta * 6.0, 0.0, 1.0))
	# animación por frames
	_anim_t += delta
	if _anim_t >= 0.11 and not _modo_brazo:
		_anim_t = 0.0
		_frame_idx = (_frame_idx + 1) % FRAMES_IDLE.size()
	_aplicar_frame()
	_nucleo.position = Vector2(0, -60)
	_capa1.position = Vector2(sin(_t * 1.3) * 6.0 - 4.0 * -_lado_suave, -66.0 + cos(_t * 1.1) * 4.0)
	_capa2.position = Vector2(cos(_t * 0.9) * 9.0 + 6.0 * -_lado_suave, -70.0 + sin(_t * 0.8) * 5.0)
	var pulso := 0.55 + 0.25 * sin(_t * 2.2) + _energia * 0.2
	_aura.modulate.a = clampf(pulso, 0.0, 1.0) * _aura_k
	for m in _mats:
		m.set_shader_parameter("energia", _energia)
	_mover_astillas(delta)
	_mover_puntos(delta)
	_overlay.queue_redraw()

func _mover_astillas(delta: float) -> void:
	var tension := 1.0 + _energia * 0.8
	for s in _shards:
		s["a"] += delta * s["v"] * tension
		var n: Polygon2D = s["n"]
		var k := 1.0 - 0.25 * _barrera
		n.position = Vector2(cos(s["a"]) * s["rx"] * k, CENTRO_Y + sin(s["a"]) * s["ry"] * k + sin(_t * 2.0 + s["ph"]) * 4.0)
		n.rotation += delta * s["rot"]

func _mover_puntos(delta: float) -> void:
	for i in _vivos.size():
		var p := _vivos[i]
		if not is_instance_valid(p) or p.muerto:
			continue
		var o: Vector2 = p.get_meta("offset")
		var dest := Vector2(o.x * _lado_suave, o.y + sin(_t * 1.7 + i * 2.0) * 3.0)
		p.position = p.position.lerp(dest, clampf(delta * 5.0, 0.0, 1.0))

func _dibujar_overlay() -> void:
	# hilos de energía entre el centro y los puntos
	var c := Vector2(0, CENTRO_Y)
	for p in _vivos:
		if is_instance_valid(p) and not p.muerto:
			var col := PLATA if p.expuesto else VIOLETA
			var pts := PackedVector2Array()
			for i in 9:
				var f := i / 8.0
				var base := c.lerp(p.position, f)
				var sacudida := sin(_t * 18.0 + f * 9.0) * 3.0 * sin(f * PI)
				pts.append(base + Vector2(0, sacudida))
			PixelDibujo.polilinea(_overlay, pts, Color(col.r, col.g, col.b, 0.7))
	# barrera de convergencia: 4 arcos que se encienden con cada corriente
	if fase >= 3:
		for i in 4:
			var lleno := i < _corrientes
			var a0 := -PI * 0.5 + i * TAU / 4.0 + 0.12
			var col2 := Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.9) if lleno else Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.18)
			PixelDibujo.arco(_overlay, c, 118.0, a0, a0 + TAU / 4.0 - 0.24, col2, 2 if lleno else 1)
			if lleno:
				PixelDibujo.arco(_overlay, c, 126.0, a0, a0 + TAU / 4.0 - 0.24, Color(PLATA.r, PLATA.g, PLATA.b, 0.6), 1)

# ------------------------------------------------------------- fases -----
func _buscar_suelo() -> float:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(0, 80), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else global_position.y

func _entrar_fase(n: int) -> void:
	fase = n
	_gen += 1
	fase_cambiada.emit(n)

func _valido(g: int) -> bool:
	return is_inside_tree() and g == _gen and activo and not _desintegrando

func _esp(s: float, g: int) -> bool:
	await get_tree().create_timer(s, false).timeout
	return _valido(g)

func _fase_1() -> void:
	var g := _gen
	Hud.mostrar_objetivo("Sobrevive: aún no puedes dañarlo. Esquiva sus ataques")
	Hud.mostrar_indicacion("Lo ROJO es peligro: salta o usa DASH para esquivar", "Lo ROJO es peligro: salta o usa DASH para esquivar")
	if not await _esp(1.4, g):
		return
	var alto_en := [false, true, false]
	for ciclo in 3:
		if not await _atk_onda(1 if ciclo == 0 else 2, 1.0, g): return
		if not await _esp(1.0, g): return
		if not await _atk_fragmentos(4 + ciclo, g): return
		if not await _esp(1.0, g): return
		if not await _atk_barrido(alto_en[ciclo], g): return
		if not await _esp(1.2, g): return
	await _fase_2()

func _fase_2() -> void:
	_entrar_fase(2)
	var g := _gen
	Hud.completar_objetivo()
	await _rugido(0.9)
	if not _valido(g): return
	_crear_puntos()
	Hud.mostrar_objetivo("Rompe sus 3 puntos débiles")
	Hud.mostrar_indicacion("1) HAB junto a un punto rompe su escudo · 2) ATK mientras brilla (4 s)", "1) HAB junto a un punto rompe su escudo · 2) ATK mientras brilla (4 s)", "habilidad_1")
	Hud.actualizar_jefe(_vida_total, _vida_total)
	await _bucle_ataques(g, 1.0 / 0.7)

func _crear_puntos() -> void:
	for i in OFFSETS_PUNTOS.size():
		var p: PuntoVulnerable = ESC_PUNTO.instantiate()
		p.vida_max = vida_por_punto
		p.radio = 10.0   # corazones medianos junto a su cuerpo (la colisión sigue igual)
		p.set_meta("offset", OFFSETS_PUNTOS[i])
		_puntos.add_child(p)
		p.position = Vector2(0, CENTRO_Y)
		p.destruido.connect(_on_punto_destruido)
		p.vida_cambiada.connect(func(_v, _m): _actualizar_barra())
		_vivos.append(p)

func _actualizar_barra() -> void:
	var suma := 0.0
	for p in _vivos:
		if is_instance_valid(p):
			suma += p.vida
	Hud.actualizar_jefe(suma, _vida_total)

func _on_punto_destruido(_p: PuntoVulnerable) -> void:
	Audio.sfx("hechizo_impacto")
	_actualizar_barra()
	_animar("herida")
	_flash(0.6)
	_sacudir(5.0, 0.3)
	var vivos := 0
	for p in _vivos:
		if is_instance_valid(p) and not p.muerto:
			vivos += 1
	if vivos == 0 and fase == 2:
		_fase_3()

func _fase_3() -> void:
	_entrar_fase(3)
	var g := _gen
	Hud.ocultar_jefe()
	Hud.ocultar_indicacion()
	await _transformar(g)
	if not _valido(g): return
	Hud.mostrar_objetivo("Recoge las 4 luces de Lumenar")
	_energia = 1.2
	_corrientes_base = int(EstadoJuego.ingredientes.get("corriente", 0))
	_corrientes = 0
	Hud.mostrar_carga_convergencia(0, 4)
	if not EstadoJuego.ingredientes_cambiados.is_connected(_on_ingrediente):
		EstadoJuego.ingredientes_cambiados.connect(_on_ingrediente)
	_crear_corrientes()
	await _bucle_ataques(g, 1.3)

func _crear_corrientes() -> void:
	var pos: Array[Vector2] = puntos_corriente.duplicate()
	var defecto := [Vector2(-170, -20), Vector2(-90, -105), Vector2(-250, -85), Vector2(-40, -25)]
	var i := 0
	while pos.size() < 4:
		pos.append(Vector2(global_position.x, _suelo_y) + defecto[i % defecto.size()])
		i += 1
	for k in 4:
		var c: IngredientePickup = ESC_CORRIENTE.instantiate()
		c.add_to_group("corrientes_jefe")
		get_parent().add_child(c)
		c.global_position = pos[k]
		c.scale = Vector2.ZERO
		create_tween().tween_property(c, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_delay(0.15 * k)

func _on_ingrediente(id: String, total: int) -> void:
	if id != "corriente" or fase != 3 or _final_listo:
		return
	_corrientes = clampi(total - _corrientes_base, 0, 4)
	_barrera = _corrientes / 4.0
	Hud.mostrar_carga_convergencia(_corrientes, 4)
	_flash(0.35)
	if _sprite and _sprite.animation == &"idle2":
		_animar("golpe2")   # cada luz de Lumenar la hiere
	if _corrientes >= 4:
		_final_listo = true
		_gen += 1 # detiene el bucle de ataques
		_convergencia_completa()

func _convergencia_completa() -> void:
	var lista: Array[String] = EstadoJuego.habilidades.duplicate()
	if not lista.is_empty() and not lista.has("habilidad_definitiva"):
		lista.append("habilidad_definitiva")
		EstadoJuego.set_habilidades(lista)
	elif lista.is_empty():
		EstadoJuego.set_habilidades(lista)
	Hud.completar_objetivo()
	Hud.mostrar_objetivo("¡Las 4 luces de Lumenar están listas! Libera la Convergencia")
	Hud.mostrar_indicacion("Pulsa I: Convergencia Etérea", "Pulsa ULT: Convergencia Etérea", "habilidad_definitiva")
	while is_inside_tree() and jugador and is_instance_valid(jugador):
		var accion: String = await jugador.accion_ejecutada
		if accion == "habilidad_definitiva":
			break
	if not is_inside_tree():
		return
	Hud.ocultar_indicacion()
	Hud.completar_objetivo()
	Hud.ocultar_carga_convergencia()
	# Vespera queda flotando en el aire con los brazos abiertos hasta que acabe la secuencia final
	var espera := 0.0
	while is_inside_tree() and jugador and is_instance_valid(jugador) and not jugador.is_using_skill and espera < 0.5:
		await get_tree().physics_frame   # la habilidad arranca un instante después de la señal
		espera += get_physics_process_delta_time()
	while is_inside_tree() and jugador and is_instance_valid(jugador) and jugador.is_using_skill:
		await get_tree().physics_frame
	if is_inside_tree() and jugador and is_instance_valid(jugador):
		jugador.iniciar_levitacion(jugador.global_position.y)
	await get_tree().create_timer(0.9, false).timeout
	convergencia_lista.emit()
	if esperar_dialogo_final and not _continuar_pedido:
		await _continuar_final_sig
	if is_inside_tree():
		await _secuencia_final()

# ---------------------------------------------------------- secuencia final ----
func _secuencia_final() -> void:
	activo = false
	_desintegrando = true
	for p in _vivos:
		if is_instance_valid(p):
			p.queue_free()
	# sello gigante bajo los pies del Guardián y uno menor bajo Vespera
	var grande := SelloAstral.invocar_en(Vector2(global_position.x, _suelo_y), false, 3.4)
	if grande:
		grande.radio = 120.0
		grande.elevacion = 120.0   # círculo vertical apoyado en el suelo, detrás del Guardián
		grande.z_index = -1
	if jugador and is_instance_valid(jugador):
		var chico := SelloAstral.invocar_en(jugador.global_position, false, 3.4)
		if chico:
			chico.radio = 55.0
			chico.elevacion = 0.0   # círculo vertical centrado en Vespera, como un halo tras ella
	_energia = 2.0
	_sacudir(4.0, 1.2)
	var tw := create_tween()
	tw.tween_property(self, "_barrera", 1.0, 0.8)
	await get_tree().create_timer(1.3, false).timeout
	if not is_inside_tree():
		return
	Hud.destello(Color("#E8EEFF"), 0.9)
	_sacudir(9.0, 0.7)
	_lluvia.emitting = true
	_runas1.emitting = false
	_runas2.emitting = false
	var dis := create_tween().set_parallel(true)
	dis.tween_property(_overlay, "modulate:a", 0.0, 0.8)
	for m in _mats:
		dis.tween_property(m, "shader_parameter/desintegrar", 1.0, 1.7).set_ease(Tween.EASE_IN)
	if _sprite:
		_animar("derrota")   # cae de rodillas y se desvanece ya arrodillada
		dis.tween_property(_sprite, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN).set_delay(0.7)
	dis.tween_property(_aura, "modulate:a", 0.0, 1.4)
	for s in _shards:
		var n: Polygon2D = s["n"]
		dis.tween_property(n, "modulate:a", 0.0, 1.2)
		s["v"] *= 4.0
		s["rx"] *= 1.8
	await get_tree().create_timer(2.2, false).timeout
	if not is_inside_tree():
		return
	_cuerpo.visible = false
	_overlay.visible = false
	Audio.sfx("jefe_derrotado")
	if jugador and is_instance_valid(jugador):
		jugador.terminar_levitacion()
	derrotado.emit()

# ------------------------------------------------------------ ataques -----
func _bucle_ataques(g: int, factor_pausa: float) -> void:
	var n := 0
	var orden := ["onda", "fragmentos", "barrido"]
	while _valido(g):
		var tipo: String = orden[n % 3]
		n += 1
		if n % 3 == 0:
			orden.shuffle()
		match tipo:
			"onda":
				if not await _atk_onda(2, factor_pausa, g): return
			"fragmentos":
				if not await _atk_fragmentos(5 if fase == 2 else 6, g): return
			"barrido":   # en la forma mágica ya no tiene guadaña: orbes de luz
				if _forma == 2:
					if not await _atk_orbes(g): return
				elif not await _atk_barrido(randf() < 0.5, g): return
		if not await _esp(1.3 * factor_pausa, g): return

func _dir_al_jugador() -> float:
	if jugador and is_instance_valid(jugador):
		var dx := jugador.global_position.x - global_position.x
		if absf(dx) > 8.0:
			return signf(dx)
	return -1.0

func _atk_onda(cantidad: int, _factor: float, g: int) -> bool:
	for i in cantidad:
		var dir := _dir_al_jugador()
		var onda: OndaSuelo = ESC_ONDA.instantiate()
		_ataques.add_child(onda)
		onda.global_position = Vector2(global_position.x + dir * 60.0, _suelo_y)
		onda.configurar(dir, 0.7, 175.0, dano_onda, arena_izq, arena_der)
		Audio.sfx("jefe_onda")
		_cargar(0.6, "magia" if _forma == 2 else "golpe_suelo")
		if not await _esp(0.7, g): return false
		_golpe(0.12)                 # la lanza baja y suelta la onda
		Audio.sfx("jefe_impacto", -6.0)
		_sacudir(2.0, 0.2)
		_flash(0.3)
		_soltar(0.45)
		if not await _esp(0.55, g): return false
	return true

## Y donde cae el fragmento dirigido a Vespera: la superficie de la repisa de luz si ella está encima.
func _y_impacto(x: float) -> float:
	if jugador == null or not is_instance_valid(jugador):
		return _suelo_y
	var pl := get_tree().get_first_node_in_group("plataformas_jefe") as PlataformasLuz
	if pl == null:
		return _suelo_y
	return pl.superficie_en(x, jugador.global_position.y, _suelo_y)

func _atk_fragmentos(cantidad: int, g: int) -> bool:
	var xs: Array[float] = []
	var jx := jugador.global_position.x if jugador and is_instance_valid(jugador) else global_position.x - 150.0
	xs.append(clampf(jx, arena_izq + 20.0, arena_der - 20.0))
	var intentos := 0
	while xs.size() < cantidad and intentos < 60:
		intentos += 1
		var x := clampf(jx + randf_range(-170.0, 170.0), arena_izq + 20.0, arena_der - 20.0)
		var libre := true
		for o in xs:
			if absf(o - x) < 34.0:
				libre = false
		if libre:
			xs.append(x)
	_cargar(0.6)                     # alza la guadaña (o las manos) y convoca los fragmentos
	_energia_pulso(0.8)
	for i in xs.size():
		var x := xs[i]
		var f: FragmentoCaida = ESC_FRAGMENTO.instantiate()
		_ataques.add_child(f)
		f.global_position = Vector2(x, _y_impacto(x) if i == 0 else _suelo_y)
		f.configurar(0.8, dano_fragmento)
		if not await _esp(0.17, g): return false
	if not await _esp(1.2, g): return false
	_soltar(0.5)
	return true

func _atk_barrido(alto: bool, g: int) -> bool:
	var dir := _dir_al_jugador()
	var b: Barrido = ESC_BARRIDO.instantiate()
	_ataques.add_child(b)
	b.global_position = Vector2(global_position.x + dir * 40.0, _suelo_y)
	b.configurar(alto, arena_izq - 10.0 if dir < 0.0 else arena_der + 10.0, 0.8, 0.45, dano_barrido)
	_cargar(0.75, "barrido")         # aviso: echa la alabarda atrás
	if not await _esp(0.8, g): return false
	_golpe(0.15)                     # barrido: la alabarda cruza por delante
	_sacudir(3.0, 0.45)
	_flash(0.4)
	if not await _esp(0.65, g): return false
	_soltar(0.4)
	return true

## Forma mágica: conjura 3 orbes en las manos; cada uno apunta (línea roja) y sale hacia Vespera.
func _atk_orbes(g: int) -> bool:
	_cargar(0.5, "magia")
	_energia_pulso(0.8)
	if not await _esp(0.45, g): return false
	for i in 3:
		var o: OrbeLuz = ESC_ORBE.instantiate()
		_ataques.add_child(o)
		o.global_position = global_position + Vector2(_lado * (14.0 + 10.0 * i), -122.0 + 14.0 * i)
		o.configurar(jugador, 0.55 + 0.25 * i, 210.0, dano_orbe, arena_izq, arena_der)
		if not await _esp(0.2, g): return false
	if not await _esp(0.6, g): return false
	_golpe(0.1)                      # suelta el hechizo
	_flash(0.35)
	if not await _esp(0.7, g): return false
	return true

## Transformación (animaciones de «Angel boss.zip», enteras y en orden):
## 1) "despertar" = starting phase 2: clava la guadaña, abre el círculo mágico, le brotan alas de plumas y se eleva.
## 2) destello que oculta el corte y "pierde" = loosing phase 1 (start, mid, end): el poder la quiebra, cae de
##    rodillas, suelta el arma y se levanta sin ella, ya en la pose de idle2 (forma mágica).
func _transformar(g: int) -> void:
	if _sprite == null:
		_forma = 2
		return
	Audio.sfx("hechizo_impacto")
	_sacudir(4.0, 0.4)
	_flash(0.5)
	_animar("despertar")
	await _esperar_frame(7, g)       # la guadaña toca el suelo: círculo mágico
	if not _valido(g): return
	Audio.sfx("hechizo_impacto")
	_sacudir(5.0, 0.5)
	_energia_pulso(0.9)
	await _esperar_frame(12, g)      # brotan las alas
	if not _valido(g): return
	Audio.sfx("jefe_rugido")
	_flash(0.7)
	_sacudir(6.0, 0.8)
	_energia_pulso(1.4)
	var s0 := _aura.scale
	var ta := create_tween()
	ta.tween_property(_aura, "scale", s0 * 1.9, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ta.tween_property(_aura, "scale", s0, 0.9).set_trans(Tween.TRANS_SINE)
	if _sprite.animation == &"despertar" and _sprite.is_playing():
		await _sprite.animation_finished
	if not _valido(g): return
	_flash(1.0)                      # tapa el paso de la pose elevada a la de pie
	_animar("pierde")
	await _sprite.animation_finished
	if not _valido(g): return
	_forma = 2
	_sprite.play("idle2")

## Espera a que la animación actual llegue al frame `f` (o termine / cambie).
func _esperar_frame(f: int, g: int) -> void:
	var anim := _sprite.animation
	while _valido(g) and _sprite.animation == anim and _sprite.is_playing() and _sprite.frame < f:
		await get_tree().process_frame

# ----------------------------------------------------------- efectos -------
func _energia_pulso(k: float) -> void:
	var base := _energia
	var tw := create_tween()
	tw.tween_property(self, "_energia", base + k, 0.4)
	tw.tween_interval(0.9)
	tw.tween_property(self, "_energia", base, 0.5)

func _rugido(dur: float) -> void:
	Audio.sfx("jefe_rugido")
	_cargar(dur * 0.6)
	_sacudir(6.0, dur)
	_flash(0.8)
	var tw := create_tween()
	tw.tween_property(self, "_energia", _energia + 0.9, dur * 0.5)
	tw.tween_property(self, "_energia", _energia + (0.0 if fase < 3 else 0.5), dur * 0.5)
	await get_tree().create_timer(dur, false).timeout
	if is_inside_tree():
		_soltar(0.4)

func _flash(k: float) -> void:
	for m in _mats:
		m.set_shader_parameter("destello", k)
		var tw := create_tween()
		tw.tween_property(m, "shader_parameter/destello", 0.0, 0.25)
	if _sprite:
		var b := 1.0 + k * 1.5
		_sprite.self_modulate = Color(b, b, b)
		create_tween().tween_property(_sprite, "self_modulate", Color.WHITE, 0.25)

func _camara() -> Camera2D:
	return get_viewport().get_camera_2d()

func _sacudir(inten: float, dur: float) -> void:
	EfectosCine.sacudir(_camara(), inten, dur)

func _on_hurtbox_area(a: Area2D) -> void:
	# el cuerpo es inmune: el proyectil arcano se disipa en chispas plateadas
	if a.owner is PersonajeBase or not ("dano" in a) or a.has_meta("consumido"):
		return
	a.set_meta("consumido", true)
	_chispas_inmune(a.global_position)
	_flash(0.15)
	if a.has_method("_destruir"):
		a.call("_destruir")
	else:
		a.queue_free()

func _chispas_inmune(pos: Vector2) -> void:
	var c := CPUParticles2D.new()
	c.one_shot = true
	c.emitting = true
	c.amount = 12
	c.lifetime = 0.4
	c.explosiveness = 1.0
	c.direction = Vector2(-_lado, -0.4)
	c.spread = 70.0
	c.initial_velocity_min = 40.0
	c.initial_velocity_max = 110.0
	c.gravity = Vector2(0, 200)
	c.scale_amount_min = 1.0
	c.scale_amount_max = 2.0
	c.color = PLATA
	c.z_index = 6
	add_child(c)
	c.global_position = pos
	get_tree().create_timer(0.8, false).timeout.connect(c.queue_free)

func _on_jugador_murio() -> void:
	activo = false
	_gen += 1
	Hud.ocultar_jefe()
