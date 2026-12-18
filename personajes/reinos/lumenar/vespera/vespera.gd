class_name Vespera
extends "res://personajes/base/personaje_base.gd"

# Vespera hereda las físicas de PersonajeBase y personaliza sus mecánicas únicas.

## Del centro del fotograma a los pies, en px del sprite (todas las hojas comparten centro).
const PIES_PX := 76.0

@export_category("Pulido de movimiento")
## Aceleración extra al cambiar de sentido en el suelo (giros más secos).
@export var giro_multiplicador: float = 1.8
## Caída mínima (px/s) para que al tocar suelo se vea la animación de aterrizaje.
@export var aterrizaje_min_vel: float = 260.0
## Deformación máxima del squash & stretch (0 = desactivado).
@export_range(0.0, 0.3, 0.01) var squash_fuerza: float = 0.12

@export_category("Combate y movilidad")
## Velocidad al caminar mientras lanza la bola en el suelo (fracción de la máxima). En el aire casi no se frena.
@export_range(0.0, 1.0, 0.05) var velocidad_lanzando: float = 0.45
## Caída rápida: mantener abajo en el aire multiplica la gravedad y sube la velocidad máxima de caída.
@export_range(1.0, 3.0, 0.05) var caida_rapida_mult: float = 1.6
@export var caida_rapida_vel_max: float = 880.0
## Tras un dash o un salto desde el dash conserva la inercia este tiempo (s) en vez de frenar en seco.
@export var inercia_dash_t: float = 0.16
@export var inercia_salto_dash_t: float = 0.3
## El dash no se puede cancelar con un salto hasta pasado este tiempo (s): evita que el salto se coma el dash.
@export var dash_salto_tras: float = 0.05

# Módulos de lógica (RefCounted, ver vespera_*.gd en esta carpeta)
var squash := VesperaSquash.new(self)
var polvo := VesperaPolvo.new(self)
var aterrizaje := VesperaAterrizaje.new(self)
var control := VesperaMovimiento.new(self)
var anim_vespera := VesperaAnimacion.new(self)
var comps_vespera := VesperaComponentes.new(self)


func _ready() -> void:
	super._ready()
	comps_vespera.configurar()
	BolaFuegoArte.precalentar()   # hornea la bola de fuego en un hilo para que el primer disparo no se note
	squash.iniciar()
	polvo.crear(squash.pos_base, squash.escala_base)


func _physics_process(delta: float) -> void:
	if not entrada_bloqueada and not is_dead:
		control.gestionar_cancelaciones()
	super._physics_process(delta)
	control.actualizar_inercia(delta)
	aterrizaje.procesar(delta)


## Aceleración de PersonajeBase, sin los ajustes de Vespera.
func get_acceleration_base() -> float:
	return super.get_acceleration()


func get_acceleration() -> float:
	return control.aceleracion()


func get_velocidad_maxima() -> float:
	return control.velocidad_maxima()


func get_multiplicador_caida() -> float:
	return caida_rapida_mult if control.cayendo_rapido() else 1.0


func get_velocidad_caida_max() -> float:
	return caida_rapida_vel_max if control.cayendo_rapido() else max_fall_speed


func perform_jump() -> void:
	super.perform_jump()
	aterrizaje.restante = 0.0
	squash.estirar()


func play_action_anim(anim_name: String) -> float:
	if animated_sprite:
		animated_sprite.speed_scale = 1.0
	aterrizaje.restante = 0.0
	return super.play_action_anim(anim_name)


func update_animations(direction: float) -> void:
	anim_vespera.actualizar(direction)
