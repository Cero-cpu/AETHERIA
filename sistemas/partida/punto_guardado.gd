class_name PuntoGuardado
extends Area2D
## Punto de guardado / checkpoint reutilizable. Visual por código (runas + rombo + partículas).
## Automático: se activa al tocarlo. Interactuable: «Descansar» (cura y guarda).
## También es spawn (grupo "spawn_points") para que Partida/SceneManager puedan colocar al jugador.

signal activado(id: String)

const HALO := "res://assets_externos/cap1/efectos/halo_teal_64.png"
const DORADO := Color("#F5CC61")
const VIOLETA_APAGADO := Color(0.55, 0.42, 0.85, 0.5)

@export var id := ""
## true: se activa al tocarlo. false: interactuable («Descansar»).
@export var automatico := true
## false = invisible y sin colisión.
@export var habilitado := true : set = set_habilitado

var _anillo: Line2D
var _rombo: Polygon2D
var _particulas: CPUParticles2D
var _interactuable: Interactuable
var _listo := false
var _t := 0.0
var _activo := false

func get_door_id() -> String:
	return id

func _ready() -> void:
	add_to_group("spawn_points")
	add_to_group("puntos_guardado")
	collision_layer = 0
	collision_mask = 2          # el jugador (vespera.tscn) está en la capa 2
	_construir()
	_listo = true
	body_entered.connect(_on_body_entered)
	if not Mundo.descubrimiento_cambiado.is_connected(_refrescar):
		Mundo.descubrimiento_cambiado.connect(_refrescar)
	set_habilitado(habilitado)
	_refrescar()

func _construir() -> void:
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 70)
	forma.shape = rect
	forma.position = Vector2(0, -32)
	add_child(forma)
	_anillo = Line2D.new()
	_anillo.width = 2.0
	_anillo.closed = true
	_anillo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 12:
		var a := TAU * i / 12.0
		_anillo.add_point(Vector2(cos(a) * 12.0, sin(a) * 4.0))
	add_child(_anillo)
	_rombo = Polygon2D.new()
	_rombo.polygon = PackedVector2Array([Vector2(0, -6), Vector2(4, 0), Vector2(0, 6), Vector2(-4, 0)])
	_rombo.position = Vector2(0, -14)
	add_child(_rombo)
	_particulas = CPUParticles2D.new()
	_particulas.amount = 12
	_particulas.lifetime = 1.6
	_particulas.direction = Vector2(0, -1)
	_particulas.spread = 25.0
	_particulas.gravity = Vector2.ZERO
	_particulas.initial_velocity_min = 6.0
	_particulas.initial_velocity_max = 14.0
	_particulas.scale_amount_min = 0.05
	_particulas.scale_amount_max = 0.1
	_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_particulas.emission_sphere_radius = 8.0
	_particulas.position = Vector2(0, -6)
	_particulas.color = Color(0.5, 1.0, 0.9, 0.6)
	if ResourceLoader.exists(HALO):
		_particulas.texture = load(HALO)
	add_child(_particulas)
	if not automatico:
		_interactuable = Interactuable.new()
		_interactuable.id = id
		_interactuable.offset_icono = Vector2(0, -52)
		var f2 := CollisionShape2D.new()
		var r2 := RectangleShape2D.new()
		r2.size = Vector2(70, 80)
		f2.shape = r2
		f2.position = Vector2(0, -34)
		_interactuable.add_child(f2)
		_interactuable.interactuado.connect(_on_interactuado)
		add_child(_interactuable)

func set_habilitado(v: bool) -> void:
	habilitado = v
	if not _listo:
		return
	visible = v
	set_deferred("monitoring", v)
	if _interactuable:
		_interactuable.habilitado = v
		_interactuable.set_deferred("monitoring", v)

func _es_actual() -> bool:
	return Partida.checkpoint.get("spawn", "") == id and Partida.checkpoint.get("sala", "") == Mundo.sala_actual

func _refrescar() -> void:
	if not _listo:
		return
	_activo = _es_actual()
	var c := DORADO if _activo else VIOLETA_APAGADO
	_anillo.default_color = c
	_rombo.color = c
	_particulas.emitting = _activo
	_particulas.color = Color(DORADO.r, DORADO.g, DORADO.b, 0.7) if _activo else Color(0.5, 1.0, 0.9, 0.5)

func _process(delta: float) -> void:
	_t += delta
	_rombo.position.y = -14.0 - sin(_t * 2.0) * 2.0
	if _activo:
		var p := 0.75 + 0.25 * sin(_t * 2.5)
		_anillo.modulate.a = p
		_rombo.modulate.a = p

func _on_body_entered(body: Node) -> void:
	if not habilitado or not automatico or not body.is_in_group("player"):
		return
	if _es_actual():
		return
	_activar()

func _on_interactuado(_i: String) -> void:
	if not habilitado:
		return
	var j := get_tree().get_first_node_in_group("player") as PersonajeBase
	if j == null or j.is_dead or j.entrada_bloqueada or DialogueManager.is_active:
		return
	j.curar(j.vida_maxima)
	_activar()

func _activar() -> void:
	Partida.activar_checkpoint(self)
	_refrescar()
	_efecto()
	activado.emit(id)

func _efecto() -> void:
	Audio.sfx("sello_astral", -6.0)
	if is_instance_valid(Hud):
		Hud.destello(Color(0.96, 0.8, 0.38), 0.25)
	var t := create_tween().set_parallel(true)
	_rombo.scale = Vector2(1.6, 1.6)
	_anillo.scale = Vector2(1.6, 1.6)
	t.tween_property(_rombo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_anillo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var l := Label.new()
	l.text = "Partida guardada"
	l.z_index = 100
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("#F5E3A8"))
	l.add_theme_color_override("font_outline_color", Color("#2A1B4A"))
	l.add_theme_constant_override("outline_size", 4)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(l)
	l.position = Vector2(-52, -60)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 30.0, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)
