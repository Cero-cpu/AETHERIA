class_name ImpMagico
extends CharacterBody2D
## Enemigo aéreo del reino Lumenar: vuelo con flotación sinusoidal, persecución a distancia de combate
## y proyectiles mágicos telegrafiados. La lógica vive en los módulos imp_*.gd de esta carpeta.

signal vida_cambiada(nueva_vida: float, vida_max: float)
signal enemigo_muerto

enum Estado { IDLE, PATRULLA, PERSECUCION, ATAQUE, HERIDO, MUERTO, STUNNED }

@export_category("Estadísticas de Imp Mágico")
@export var vida_maxima: float = 30.0
@export var velocidad_vuelo: float = 75.0
@export var velocidad_persecucion: float = 115.0
@export var aceleracion: float = 480.0
@export var friccion: float = 380.0
@export var dano_contacto: float = 8.0
@export var fuerza_retroceso: float = 220.0
@export var duracion_hitstun: float = 0.22

@export_category("Comportamiento Aéreo")
@export var amplitud_flotacion: float = 9.0
@export var frecuencia_flotacion: float = 3.2
@export var altura_preferida_jugador: float = -42.0 # Altura por encima del jugador al volar
@export var distancia_combate: float = 135.0 # Distancia horizontal preferida antes de disparar

@export_category("Ataque a Distancia")
@export var cooldown_ataque: float = 2.2
@export var tiempo_anticipacion: float = 0.32
@export var tiempo_recuperacion: float = 0.28

var estado_actual: Estado = Estado.IDLE
var vida_actual: float = 30.0
var direccion_mirada: float = 1.0 # 1.0 = Derecha, -1.0 = Izquierda
var objetivo_jugador: Node2D = null
var timer_cooldown: float = 0.0
var tiempo_flotacion: float = 0.0
var material_hit: ShaderMaterial
var esta_atacando: bool = false

# Módulos de lógica (RefCounted, ver imp_*.gd en esta carpeta)
var ia := ImpIA.new(self)
var persecucion := ImpPersecucion.new(self)
var ataque := ImpAtaque.new(self)
var dano := ImpDano.new(self)
var muerte := ImpMuerte.new(self)
var efectos := ImpEfectos.new(self)
var animacion := ImpAnimacion.new(self)
var deteccion := ImpDeteccion.new(self)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_deteccion: Area2D = $AreaDeteccion
@onready var area_rango_ataque: Area2D = $AreaRangoAtaque
@onready var hitbox: Area2D = $Hitbox
@onready var hurtbox: Area2D = $Hurtbox
@onready var punto_disparo: Marker2D = $PuntoDisparo


func _ready() -> void:
	add_to_group("enemigos")
	# Capa 4 (enemigos), colisiona con Capa 1 (mundo/obstáculos)
	collision_layer = 4
	collision_mask = 1
	vida_actual = vida_maxima
	efectos.preparar()
	deteccion.conectar()
	animacion.reproducir("idle")


func _physics_process(delta: float) -> void:
	ia.procesar(delta)


func recibir_dano(cantidad: float, origen_impacto: Vector2 = Vector2.ZERO) -> void:
	dano.recibir(cantidad, origen_impacto)


func aplicar_stun(duracion: float) -> void:
	dano.aplicar_stun(duracion)


func esta_stunned() -> bool:
	return estado_actual == Estado.STUNNED
