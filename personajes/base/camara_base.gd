class_name CamaraBase
extends Camera2D

@export_category("Enfoque y Zoom")
## Con tilesets de 38x38, un zoom de 2.5 a 3.0 enfoca mucho mejor al personaje
@export var target_zoom: Vector2 = Vector2(2.6, 2.6)
## Offset para centrar al personaje ligeramente más abajo en pantalla y ver más terreno
@export var camera_offset: Vector2 = Vector2(0, -15.0)

@export_category("Look-ahead y Drag")
## Adelanto (px de mundo) en la dirección de movimiento; 0 = desactivado.
@export var look_ahead: float = 36.0
@export var look_ahead_suavizado: float = 4.0
@export var drag_margen_horizontal: float = 0.06
@export var drag_margen_superior: float = 0.18
@export var drag_margen_inferior: float = 0.12

@export_category("Screen Shake (trauma)")
## Desplazamiento máximo (px de mundo) con trauma = 1. La amplitud es proporcional a trauma².
@export var shake_max_offset: float = 10.0
@export var shake_decaimiento: float = 1.8

@export_category("Límites del Mapa")
@export var tilemap_group: String = "tilemap"
@export var smoothing_speed_val: float = 6.0
## Sube el zoom lo necesario para que la vista nunca sea mayor que los tilemaps de la sala (nada de fondo vacío en pantallas anchas).
@export var ajustar_zoom_a_limites: bool = false   # lo activa el director en interiores

var limites := CamaraLimites.new(self)
var _jugador: PersonajeBase = null
var _look_x: float = 0.0
var _trauma: float = 0.0
var _decay: float = 1.8

func _ready() -> void:
	# Sincronizada con la física del personaje: evita el temblor del suavizado en pixel art.
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_jugador = get_parent() as PersonajeBase
	# Aplicar el zoom para enfocar adecuadamente al personaje con tileset 38x38
	zoom = target_zoom
	offset = camera_offset

	# Asegura que el seguimiento de la cámara esté centrado y sea fluido
	position_smoothing_enabled = true
	position_smoothing_speed = smoothing_speed_val
	drag_horizontal_enabled = true
	drag_vertical_enabled = true
	drag_left_margin = drag_margen_horizontal
	drag_right_margin = drag_margen_horizontal
	drag_top_margin = drag_margen_superior
	drag_bottom_margin = drag_margen_inferior

	await get_tree().process_frame
	setup_fixed_limits()
	limites.forzar_zoom_minimo()
	# Sin deslizamiento desde la posición anterior al cargar una zona nueva.
	reset_smoothing()

## Añade trauma (0..1). Lo usa Juice.shake() y EfectosCine.sacudir().
func agregar_trauma(cantidad: float, decaimiento: float = 1.8) -> void:
	_trauma = minf(1.0, _trauma + cantidad)
	_decay = decaimiento

## Sacudida con intensidad en px de mundo y duración (compatibilidad con EfectosCine).
func sacudir_px(intensidad: float, dur: float) -> void:
	var t := sqrt(clampf(intensidad / maxf(shake_max_offset, 0.01), 0.0, 1.0))
	_trauma = maxf(_trauma, t)
	_decay = maxf(t / maxf(dur, 0.05), 0.2)

func _physics_process(delta: float) -> void:
	limites.forzar_zoom_minimo()
	# Look-ahead suavizado hacia donde se mueve el personaje.
	var objetivo := 0.0
	if look_ahead > 0.0 and is_instance_valid(_jugador) and absf(_jugador.velocity.x) > 20.0:
		objetivo = signf(_jugador.velocity.x) * look_ahead
	_look_x = lerpf(_look_x, objetivo, 1.0 - exp(-look_ahead_suavizado * delta))
	# Shake por trauma: amplitud ∝ trauma², redondeado al píxel de mundo.
	var sacudida := Vector2.ZERO
	if _trauma > 0.0:
		var a := _trauma * _trauma * shake_max_offset
		sacudida = Vector2(randf_range(-a, a), randf_range(-a, a)).round()
		_trauma = maxf(0.0, _trauma - _decay * delta)
	offset = limites.limitar_offset(camera_offset + Vector2(roundf(_look_x), 0.0) + sacudida)

## Zoom mínimo con el que la vista cabe dentro de limit_*.
func zoom_minimo() -> float:
	return limites.zoom_minimo()

func setup_fixed_limits() -> void:
	limites.fijar_limites()
