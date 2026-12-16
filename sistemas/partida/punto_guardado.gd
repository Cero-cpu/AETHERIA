@tool
class_name PuntoGuardado
extends Area2D
## Punto de guardado / checkpoint reutilizable. Visual pixel art (base rúnica + cristal flotante + chispas cuadradas).
## Automático: se activa al tocarlo. Interactuable: «Descansar» (cura y guarda).
## También es spawn (grupo "spawn_points") para que Partida/SceneManager puedan colocar al jugador.
## @tool solo para verse en el editor (pedestal + cristal) y poder moverlo; la lógica corre solo en el juego.
## Si una escena tiene un PuntoGuardado con el mismo id que mundo_cap1.gd, Mundo usa el de la escena.

signal activado(id: String)

const TEX := "res://assets/mundo/checkpoint/%s_%s.png"
const CIAN := Color("#7FF0E0")
const Y_CRISTAL := -40.0

@export var id := ""
## true: se activa al tocarlo. false: interactuable («Descansar»).
@export var automatico := true
## false = invisible y sin colisión.
@export var habilitado := true : set = set_habilitado

var _base: Sprite2D
var _cristal: Sprite2D
var _tex := {}
var _particulas: CPUParticles2D
var _interactuable: Interactuable
var _listo := false
var _t := 0.0
var _activo := false

func get_door_id() -> String:
	return id

func _ready() -> void:
	if Engine.is_editor_hint():
		_vista_previa_editor()
		return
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

## Solo editor: pedestal y cristal apagados (sin dueño, no se guardan en la escena). Atenuado si no está habilitado.
func _vista_previa_editor() -> void:
	var base := Sprite2D.new()
	base.texture = load(TEX % ["pedestal", "apagado"])
	base.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base.centered = false
	base.offset = Vector2(-24, -19)
	add_child(base)
	var cristal := Sprite2D.new()
	cristal.texture = load(TEX % ["cristal", "apagado"])
	cristal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cristal.position = Vector2(0, Y_CRISTAL)
	add_child(cristal)
	modulate.a = 1.0 if habilitado else 0.5

func _construir() -> void:
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 70)
	forma.shape = rect
	forma.position = Vector2(0, -32)
	add_child(forma)
	for parte in ["pedestal", "cristal"]:
		for est in ["apagado", "activo"]:
			_tex[parte + est] = load(TEX % [parte, est])
	_base = Sprite2D.new()
	_base.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_base.centered = false   # origen en la base: el pulso de escala crece hacia arriba, no se hunde en el suelo
	_base.offset = Vector2(-24, -19)
	add_child(_base)
	_cristal = Sprite2D.new()
	_cristal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cristal.centered = true
	_cristal.position = Vector2(0, Y_CRISTAL)
	add_child(_cristal)
	_particulas = CPUParticles2D.new()
	_particulas.amount = 12
	_particulas.lifetime = 1.6
	_particulas.direction = Vector2(0, -1)
	_particulas.spread = 25.0
	_particulas.gravity = Vector2.ZERO
	_particulas.initial_velocity_min = 6.0
	_particulas.initial_velocity_max = 14.0
	_particulas.scale_amount_min = 1.0
	_particulas.scale_amount_max = 1.0
	_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_particulas.emission_sphere_radius = 10.0
	_particulas.position = Vector2(0, -30)
	_particulas.color = Color(0.5, 1.0, 0.9, 0.6)
	add_child(_particulas)
	if not automatico:
		_interactuable = Interactuable.new()
		_interactuable.id = id
		_interactuable.offset_icono = Vector2(0, -84)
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
	var est := "activo" if _activo else "apagado"
	_base.texture = _tex["pedestal" + est]
	_cristal.texture = _tex["cristal" + est]
	_particulas.emitting = _activo
	_particulas.color = Color(CIAN.r, CIAN.g, CIAN.b, 0.75)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	# flota de a un píxel entero para no romper el pixel art
	_cristal.position.y = Y_CRISTAL + roundf(sin(_t * 2.0) * 2.0)
	_cristal.modulate = Color.WHITE
	if _activo:
		var p := 0.85 + 0.15 * sin(_t * 2.5)
		_cristal.modulate = Color(p, p, p, 1.0)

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
		Hud.destello(CIAN, 0.25)
	var t := create_tween().set_parallel(true)
	_cristal.scale = Vector2(1.6, 1.6)
	_base.scale = Vector2(1.25, 1.25)
	t.tween_property(_cristal, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_base, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var l := Label.new()
	l.text = "Partida guardada"
	l.z_index = 100
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("#F5E3A8"))
	l.add_theme_color_override("font_outline_color", Color("#2A1B4A"))
	l.add_theme_constant_override("outline_size", 4)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(l)
	l.position = Vector2(-52, -96)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 30.0, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)
