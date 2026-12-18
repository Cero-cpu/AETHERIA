class_name Goblin
extends CharacterBody2D
## Enemigo terrestre del reino Sylvaneth: patrulla, persecución, tajo de daga, huida guionizada,
## salto de impacto y hit flash. La lógica vive en los módulos goblin_*.gd de esta carpeta.

signal vida_cambiada(nueva_vida: float, vida_max: float)
signal enemigo_muerto

enum Estado { PATRULLA, PERSECUCION, HERIDO, MUERTO, STUNNED, ATAQUE }

@export_category("Estadísticas de Goblin")
@export var vida_maxima: float = 40.0
@export var velocidad_patrulla: float = 65.0
@export var velocidad_persecucion: float = 120.0
@export var aceleracion: float = 850.0
@export var friccion: float = 1100.0
@export var dano_contacto: float = 12.0
@export var fuerza_retroceso: float = 240.0
@export var fuerza_salto_impacto: float = -190.0 # Impulso hacia arriba al recibir un golpe
@export var gravedad: float = 1150.0
@export var duracion_hitstun: float = 0.2

@export_category("Configuración IA")
@export var tiempo_espera_giro: float = 0.45

@export_category("Ataque con daga")
@export var dano_ataque: float = 18.0
@export var rango_ataque: float = 34.0  ## distancia horizontal a la que empieza el tajo
@export var cooldown_ataque: float = 1.1
@export var impulso_tajo: float = 170.0  ## pequeño avance al soltar el tajo

var estado_actual: Estado = Estado.PATRULLA
var vida_actual: float = 40.0
var direccion_movimiento: float = 1.0 # 1.0 = Derecha, -1.0 = Izquierda
var objetivo_jugador: Node2D = null
var timer_espera: float = 0.0
var esta_parado: bool = false
var material_hit: ShaderMaterial
var esta_stunned: bool = false
## Huida guionizada (p. ej. la criatura de los ruidos de e2): ignora al jugador y no daña.
var huyendo: bool = false

# Módulos de lógica (RefCounted, ver goblin_*.gd en esta carpeta)
var ia := GoblinIA.new(self)
var movimiento := GoblinMovimiento.new(self)
var huida := GoblinHuida.new(self)
var ataque := GoblinAtaque.new(self)
var dano := GoblinDano.new(self)
var efectos := GoblinEfectos.new(self)
var animacion := GoblinAnimacion.new(self)
var deteccion := GoblinDeteccion.new(self)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detector_suelo: RayCast2D = $DetectorSuelo
@onready var detector_pared: RayCast2D = $DetectorPared
@onready var area_deteccion: Area2D = $AreaDeteccion
@onready var hitbox: Area2D = $Hitbox
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox_ataque: Area2D = get_node_or_null("HitboxAtaque")


func _ready() -> void:
	add_to_group("enemigos")
	# Capa 4 (enemigos), solo choca físicamente con Capa 1 (mundo): no empuja al jugador
	# pero sus Hitboxes y Hurtboxes se siguen detectando.
	collision_layer = 4
	collision_mask = 1
	vida_actual = vida_maxima
	efectos.preparar()
	deteccion.conectar()


func _physics_process(delta: float) -> void:
	ia.procesar(delta)


## Huida guionizada: corre hacia `dir` (+1 derecha / -1 izquierda) y salta lo que le cierre el paso.
func huir(dir: float, vel: float = 240.0) -> void:
	huida.iniciar(dir, vel)


func recibir_dano(cantidad: float, origen_impacto: Vector2 = Vector2.ZERO) -> void:
	dano.recibir(cantidad, origen_impacto)


func aplicar_stun(duracion: float) -> void:
	dano.aplicar_stun(duracion)
