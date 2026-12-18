class_name ProyectilVespera
extends Area2D

# ==========================================================
# BOLA DE FUEGO DE VESPERA
# Avanza en línea recta hasta chocar o agotar su tiempo. El arte lo dibuja BolaFuegoArte (por código).
# Sale pequeña y acelera, deja brasas, su halo parpadea y al chocar estalla.
# ==========================================================

@export var velocidad: float = 500.0
@export var tiempo_vida_maximo: float = 4.0
@export var dano: float = 20.0  # Leído por el Hurtbox del enemigo
## Tiempo (s) que tarda en alcanzar la velocidad máxima al salir.
@export var tiempo_aceleracion: float = 0.12
@export_range(0.2, 1.0, 0.05) var velocidad_inicial: float = 0.55

var direccion: Vector2 = Vector2.RIGHT
var _ya_impacto: bool = false  # Evita doble daño
var _vida: float = 0.0
var _brasas: CPUParticles2D

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_sprite.sprite_frames = BolaFuegoArte.proyectil()
	_sprite.flip_h = direccion.x < 0.0
	_sprite.frame = randi() % BolaFuegoArte.CUADROS_PROYECTIL
	_sprite.play("default")
	# nace pequeña y se hincha: se siente salir de la mano
	_sprite.scale = Vector2.ONE * BolaFuegoArte.ESCALA * 0.45
	create_tween().tween_property(_sprite, "scale", Vector2.ONE * BolaFuegoArte.ESCALA, 0.09) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_crear_brasas()

func _physics_process(delta: float) -> void:
	var k := velocidad_inicial + (1.0 - velocidad_inicial) * clampf(_vida / maxf(tiempo_aceleracion, 0.001), 0.0, 1.0)
	position += direccion * velocidad * k * delta
	_sprite.position.y = roundf(sin(_vida * 38.0) * 0.8)   # temblor leve de llama
	# Tiempo de vida por acumulador (sin crear un SceneTreeTimer por proyectil)
	_vida += delta
	if _vida >= tiempo_vida_maximo:
		_destruir(0.5)

func _crear_brasas() -> void:
	_brasas = CPUParticles2D.new()
	_brasas.amount = 16
	_brasas.lifetime = 0.38
	_brasas.local_coords = false
	_brasas.position = Vector2(-direccion.x * 9.0, 0.0)
	_brasas.direction = Vector2(-direccion.x, -0.25)
	_brasas.spread = 28.0
	_brasas.initial_velocity_min = 16.0
	_brasas.initial_velocity_max = 48.0
	_brasas.gravity = Vector2(0, -26)
	_brasas.scale_amount_min = 1.0
	_brasas.scale_amount_max = 1.9
	_brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_brasas.emission_sphere_radius = 3.0
	var rampa := Gradient.new()
	rampa.set_color(0, BolaFuegoArte.C_ROSA)
	rampa.set_color(1, Color(BolaFuegoArte.C_VIOLETA, 0.0))
	_brasas.color_ramp = rampa
	add_child(_brasas)

## El daño lo aplica la Hurtbox del enemigo (lee `dano`); aquí solo se consume la bola.
func _on_area_entered(area: Area2D) -> void:
	if _ya_impacto:
		return
	# Ignorar si el área pertenece al personaje jugador
	if area.owner is PersonajeBase:
		return
	# Hurtbox de enemigo (capa 4)
	if area.collision_layer & 4:
		_ya_impacto = true
		Juice.shake(0.05)
		_destruir(1.0)

## Suelo y paredes (TileMapLayer / StaticBody2D)
func _on_body_entered(body: Node2D) -> void:
	if _ya_impacto:
		return
	if body is TileMapLayer or body is StaticBody2D:
		_ya_impacto = true
		_destruir(0.85)

func _destruir(escala_estallido: float) -> void:
	_ya_impacto = true
	var padre := get_parent()
	if padre:
		BolaFuegoArte.lanzar_impacto(padre, global_position, escala_estallido)
		if _brasas:
			_brasas.emitting = false
			_brasas.reparent(padre)   # las brasas que ya volaban terminan de apagarse solas
			get_tree().create_timer(0.5, false).timeout.connect(_brasas.queue_free)
	queue_free()
