class_name ProyectilVespera
extends Area2D

# ==========================================================
# PROYECTIL DE BOLA DE ENERGÍA DE VESPERA
# Avanza en línea recta hasta impactar una colisión o agotar su tiempo de vida
# ==========================================================

@export var velocidad: float = 500.0
@export var tiempo_vida_maximo: float = 4.0
@export var dano: float = 20.0  # Leído por el Hurtbox del enemigo

var direccion: Vector2 = Vector2.RIGHT
var _ya_impacto: bool = false  # Evita doble daño
var _vida: float = 0.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direccion * velocidad * delta
	# Tiempo de vida por acumulador (sin crear un SceneTreeTimer por proyectil)
	_vida += delta
	if _vida >= tiempo_vida_maximo:
		_destruir()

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
		_destruir()

## Suelo y paredes (TileMapLayer / StaticBody2D)
func _on_body_entered(body: Node2D) -> void:
	if _ya_impacto:
		return
	if body is TileMapLayer or body is StaticBody2D:
		_ya_impacto = true
		_destruir()

func _destruir() -> void:
	queue_free()
