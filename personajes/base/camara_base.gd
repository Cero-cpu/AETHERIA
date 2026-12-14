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
	_forzar_zoom_minimo()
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
	_forzar_zoom_minimo()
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
	offset = _limitar_offset(camera_offset + Vector2(roundf(_look_x), 0.0) + sacudida)

## Zoom mínimo con el que la vista cabe dentro de limit_*. 0 si los límites aún no se calcularon.
func zoom_minimo() -> float:
	var ancho := float(limit_right - limit_left)
	var alto := float(limit_bottom - limit_top)
	if ancho <= 0.0 or alto <= 0.0 or ancho > 1000000.0 or alto > 1000000.0:
		return 0.0
	var vista := get_viewport_rect().size
	return maxf(vista.x / ancho, vista.y / alto)

func _forzar_zoom_minimo() -> void:
	if not ajustar_zoom_a_limites:
		return
	var z := zoom_minimo()
	if z > 0.0 and zoom.x < z:
		zoom = Vector2(z, z)

## Godot aplica `offset` DESPUÉS de los límites: sin esto el look-ahead y el shake enseñarían el vacío en los bordes.
## Recorta el offset (base + look-ahead + shake) para que la vista siga dentro de limit_*.
func _limitar_offset(deseado: Vector2) -> Vector2:
	var mitad := get_viewport_rect().size / zoom * 0.5
	var base := get_screen_center_position() - offset   # centro ya limitado, sin offset
	var lo := Vector2(limit_left - base.x + mitad.x, limit_top - base.y + mitad.y)
	var hi := Vector2(limit_right - base.x - mitad.x, limit_bottom - base.y - mitad.y)
	var r := deseado
	for i in 2:
		# Se limita también la base: si no, en el tope de la sala asoman camera_offset px de vacío.
		# Solo si la vista es más grande que la zona (l > h) no hay nada que recortar.
		r[i] = camera_offset[i] if lo[i] > hi[i] else clampf(deseado[i], lo[i], hi[i])
	return r

func setup_fixed_limits() -> void:
	var tilemaps = get_tree().get_nodes_in_group(tilemap_group)
	if tilemaps.is_empty():
		return

	var combined_rect: Rect2i
	var first: bool = true

	for map in tilemaps:
		if map is TileMapLayer:
			var used_rect = map.get_used_rect()
			if used_rect.size == Vector2i.ZERO:
				continue
			if first:
				combined_rect = used_rect
				first = false
			else:
				combined_rect = combined_rect.merge(used_rect)

	if first:
		return 

	var sample_map = tilemaps[0] as TileMapLayer
	var tile_size = sample_map.tile_set.tile_size

	# Convertimos el rectángulo total ocupado por los bloques a píxeles
	limit_left = combined_rect.position.x * tile_size.x
	limit_top = combined_rect.position.y * tile_size.y
	limit_right = combined_rect.end.x * tile_size.x
	limit_bottom = combined_rect.end.y * tile_size.y
