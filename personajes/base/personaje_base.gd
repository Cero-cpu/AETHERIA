class_name PersonajeBase
extends CharacterBody2D

# ==========================================================
# PARÁMETROS CONFIGURABLES DE FÍSICA Y MOVIMIENTO
# ==========================================================
@export_category("Movimiento Horizontal")
@export var max_speed: float = 130.0
@export var time_to_max_speed: float = 0.06
@export var time_to_stop: float = 0.04
@export var air_control_multiplier: float = 0.9

@export_category("Salto y Caída")
@export var jump_height: float = 56.0
@export var jump_time_to_peak: float = 0.22
@export var jump_time_to_descent: float = 0.30
@export var max_fall_speed: float = 340.0
## Cerca del ápice del salto (|vel.y| < umbral) la gravedad se multiplica por apex_gravity_multiplier (breve "flotación").
@export var apex_umbral: float = 90.0
@export_range(0.2, 1.0, 0.05) var apex_gravity_multiplier: float = 0.6

@export_category("Mecánicas Avanzadas (Game Feel)")
@export var max_jumps: int = 2
## Corner correction: al subir y rozar una esquina con menos de estos px, se desliza al costado en vez de chocar.
@export var corner_correction_px: float = 6.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var variable_jump_multiplier: float = 0.5
## Ventana (s) en que una pulsación de ataque/dash/habilidad se recuerda si el personaje está ocupado.
@export var accion_buffer_time: float = 0.2

@export_category("Retroceso al recibir daño")
@export var knockback_fuerza: float = 110.0
@export var knockback_vertical: float = 80.0
@export var knockback_duracion: float = 0.14

@export_category("Habilidades y Dash Base")
@export var dash_speed: float = 300.0
@export var dash_duration: float = 0.18

# ==========================================================
# SISTEMA DE SONIDOS Y AUDIO DEL PERSONAJE
# ==========================================================
@export_category("Sistema de Sonidos")
@export var sonido_salto: AudioStream
@export var sonido_ataque: AudioStream
@export var sonido_habilidad: AudioStream
@export var sonido_definitiva: AudioStream
@export var sonido_recibir_dano: AudioStream
@export var sonido_morir: AudioStream
@export var sonido_taunt: AudioStream

@export_group("Configuración de Audio")
@export var audio_bus: String = "Master"
@export var volumen_sonidos_db: float = 0.0
@export var variar_pitch: bool = true
@export var pitch_min: float = 0.95
@export var pitch_max: float = 1.05

@export_group("Comportamiento Taunt (Idle Prolongado)")
@export var tiempo_para_taunt: float = 6.0
@export var anim_taunt: String = "taunt"
@export var anim_taunt_fallbacks: Array[String] = ["idle_taunt", "burla"]

@export_category("Estadísticas de Vida y Combate")
@export var vida_maxima: float = 100.0

# ==========================================================
# VARIABLES INTERNAS DE FÍSICA Y ESTADO
# ==========================================================
var jump_velocity: float
var jump_gravity: float
var fall_gravity: float

var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var _salto_cortable := false
var _buffer_acciones: Dictionary = {}
var _knockback_t := 0.0
var jumps_left: int = 0
var facing_direction: float = 1.0

# Banderas de estado (compatibilidad y consulta externa)
var is_attacking: bool = false
var is_dashing: bool = false
var is_using_skill: bool = false
var is_hit: bool = false
var is_dead: bool = false
var is_taunting: bool = false
var tiempo_inactividad: float = 0.0
var taunt_ejecutado: bool = false
var action_timer: float = 0.0
var vida_actual: float = 100.0

# Registro modular de componentes y sistema de sonidos
var componentes_mecanicas: Array[MecanicaBase] = []
var sistema_sonidos: Node2D = null

# Señales de eventos del personaje
signal sonido_reproducido(tipo: String, stream: AudioStream)
signal taunt_iniciado()
signal taunt_finalizado()
signal vida_cambiada(nueva_vida: float, vida_max: float)
signal dano_recibido(cantidad: float, vida_restante: float)
signal personaje_murio()
signal accion_ejecutada(accion: String)

# --- Control externo (directores de escena / capítulos) ---
## Bloquea el input del jugador (cinemáticas). La gravedad sigue aplicándose.
var entrada_bloqueada := false
## Dirección horizontal forzada (-1, 0, 1) mientras entrada_bloqueada es true.
var direccion_forzada := 0.0
## Ignora todo daño mientras es true.
var invulnerable := false
## Acciones permitidas (nombres de action_name). Vacío = todas.
var acciones_permitidas: Array[String] = []
@export var tiempo_invulnerable_tras_golpe := 1.0
var _tween_parpadeo: Tween = null
## Invulnerabilidad propia del parpadeo post-golpe (no pisa `invulnerable` de los directores).
var _invuln_golpe := false
var _hit_timer := 0.0
var _frame_bloqueo := -100
var _clic_ataque := false
## Si Vespera cae por debajo de esta Y global, muere (caída al vacío).
@export var limite_caida_y := 600.0

## Cinemática del final del jefe: true mientras el personaje levita (ver iniciar_levitacion).
var levitando := false

# Módulos de lógica (RefCounted, ver personajes/base/componentes/personaje_*.gd)
var fisica := PersonajeFisica.new(self)
var movimiento := PersonajeMovimiento.new(self)
var entrada := PersonajeEntrada.new(self)
var vida := PersonajeVida.new(self)
var golpe := PersonajeGolpe.new(self)
var taunt := PersonajeTaunt.new(self)
var levitacion := PersonajeLevitacion.new(self)
var mecanicas := PersonajeMecanicas.new(self)
var anim_fin := PersonajeAnimFin.new(self)
var animacion := PersonajeAnimacion.new(self)
var audio := PersonajeAudio.new(self)
var estados := PersonajeEstados.new(self)
var ciclo := PersonajeCiclo.new(self)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("jugador")
	# El jugador existe en Capa 2 y solo choca físicamente con Capa 1 (Mundo/Escenario)
	collision_layer = 2
	collision_mask = 1
	vida_actual = vida_maxima
	calculate_physics_parameters()
	if animated_sprite:
		animated_sprite.animation_finished.connect(_on_action_anim_completed)
		animated_sprite.animation_looped.connect(_on_action_anim_completed)
	audio.inicializar()
	mecanicas.inicializar()
	Audio.registrar_personaje(self)


func _physics_process(delta: float) -> void:
	ciclo.procesar(delta)


func _unhandled_input(event: InputEvent) -> void:
	entrada.manejar_evento(event)


# --- Física y salto ---
func calculate_physics_parameters() -> void:
	fisica.calcular_parametros()


func perform_jump() -> void:
	fisica.perform_jump()


func get_velocidad_maxima() -> float:
	return max_speed


func get_multiplicador_caida() -> float:
	return 1.0


func get_velocidad_caida_max() -> float:
	return max_fall_speed


func get_acceleration() -> float:
	var accel := max_speed / maxf(time_to_max_speed, 0.001)
	return accel if is_on_floor() else accel * air_control_multiplier


func get_deceleration() -> float:
	var decel := max_speed / maxf(time_to_stop, 0.001)
	return decel if is_on_floor() else decel * air_control_multiplier


# --- Entrada y acciones ---
func is_action_just_pressed_safe(action: String) -> bool:
	return entrada.just_pressed_safe(action)


func is_action_just_released_safe(action: String) -> bool:
	return entrada.just_released_safe(action)


## Consulta si el personaje está ocupado ejecutando alguna acción o recibiendo un golpe
func is_action_busy() -> bool:
	if is_dead or is_attacking or is_dashing or is_using_skill or is_hit:
		return true
	for comp in componentes_mecanicas:
		if comp.esta_activa():
			return true
	return false


func start_dash() -> void:
	if is_taunting:
		cancelar_taunt()
	var comp := mecanicas.buscar_por_tipo(MecanicaDash)
	if comp:
		comp.ejecutar_mecanica()


func start_attack() -> void:
	if is_taunting:
		cancelar_taunt()
	var comp := mecanicas.buscar_por_tipo(MecanicaAtaque)
	if comp:
		comp.ejecutar_mecanica()


func start_skill_1() -> void:
	if is_taunting:
		cancelar_taunt()
	mecanicas.lanzar_habilidad("habilidad_1")


func start_ultimate() -> void:
	if is_taunting:
		cancelar_taunt()
	mecanicas.lanzar_habilidad("habilidad_definitiva", "MecanicaDefinitiva")


func _buscar_componente_por_tipo(tipo: Variant) -> MecanicaBase:
	return mecanicas.buscar_por_tipo(tipo)


func _cancelar_mecanicas() -> void:
	mecanicas.cancelar_todas()


func _on_action_anim_completed() -> void:
	anim_fin.procesar()


# --- Sonidos ---
func reproducir_sonido(stream: AudioStream, con_pitch_random: bool = true, offset_db: float = 0.0) -> AudioStreamPlayer2D:
	return audio.reproducir(stream, con_pitch_random, offset_db)


func reproducir_sonido_salto() -> void:
	audio.evento("salto", sonido_salto, true)


func reproducir_sonido_ataque() -> void:
	audio.evento("ataque", sonido_ataque, true)


func reproducir_sonido_habilidad() -> void:
	audio.evento("habilidad", sonido_habilidad, false)


func reproducir_sonido_definitiva() -> void:
	audio.evento("definitiva", sonido_definitiva, false)


func reproducir_sonido_recibir_dano() -> void:
	audio.evento("recibir_dano", sonido_recibir_dano, true)


func reproducir_sonido_morir() -> void:
	audio.evento("morir", sonido_morir, false)


func reproducir_sonido_taunt() -> void:
	audio.evento("taunt", sonido_taunt, false)


# --- Taunt ---
func ejecutar_taunt() -> void:
	taunt.ejecutar()


func cancelar_taunt() -> void:
	taunt.cancelar()


# --- Vida, daño y muerte ---
func recibir_dano(cantidad: float, origen: Vector2 = Vector2.ZERO) -> void:
	vida.recibir_dano(cantidad, origen)


func curar(cantidad: float) -> void:
	vida.curar(cantidad)


func revivir(pos: Vector2) -> void:
	vida.revivir(pos)


func recibir_hit(_danio: float = 0.0) -> void:
	vida.recibir_hit()


func morir() -> void:
	vida.morir()


# --- Levitación cinemática ---
func iniciar_levitacion(y_objetivo: float, anim: String = "definitiva", frame_pose: int = 11) -> void:
	levitacion.iniciar(y_objetivo, anim, frame_pose)


func terminar_levitacion() -> void:
	levitacion.terminar()


# --- Animaciones ---
func play_action_anim(anim_name: String) -> float:
	return animacion.play_action(anim_name)


func update_animations(direction: float) -> void:
	animacion.actualizar(direction)


func play_anim_if_exists(anim_name: String) -> bool:
	return animacion.play_si_existe(anim_name)
