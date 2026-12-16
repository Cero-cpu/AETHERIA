extends "res://personajes/base/personaje_base.gd"

# Vespera hereda las físicas de PersonajeBase y personaliza sus mecánicas únicas.

const MecanicaAtaqueVesperaScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_ataque_vespera.gd")
const MecanicaDashVesperaScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_dash_vespera.gd")
const MecanicaHabilidad1VesperaScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_habilidad1_vespera.gd")
const MecanicaDefinitivaVesperaScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_definitiva_vespera.gd")
const NOMBRES_COMPONENTE := {
	MecanicaAtaqueVesperaScript: "MecanicaAtaqueVespera",
	MecanicaDashVesperaScript: "MecanicaDashVespera",
	MecanicaHabilidad1VesperaScript: "MecanicaHabilidad1Vespera",
	MecanicaDefinitivaVesperaScript: "MecanicaDefinitivaVespera",
}
## Del centro del fotograma a los pies, en px del sprite (todas las hojas comparten centro).
const PIES_PX := 76.0
const DURACION_ATERRIZAJE := 3.0 / 18.0

@export_category("Pulido de movimiento")
## Aceleración extra al cambiar de sentido en el suelo (giros más secos).
@export var giro_multiplicador: float = 1.8
## Caída mínima (px/s) para que al tocar suelo se vea la animación de aterrizaje.
@export var aterrizaje_min_vel: float = 260.0
## Deformación máxima del squash & stretch (0 = desactivado).
@export_range(0.0, 0.3, 0.01) var squash_fuerza: float = 0.12

var _escala_base := Vector2.ONE
var _pos_base := Vector2.ZERO
var _squash := Vector2.ZERO
var _en_suelo_prev := true
var _vel_y_aire := 0.0
var _aterrizando := 0.0
var _polvo: CPUParticles2D

func _ready() -> void:
	super._ready()
	_configurar_componentes_vespera()
	if animated_sprite:
		_escala_base = animated_sprite.scale
		_pos_base = animated_sprite.position
	_crear_polvo()

# ==========================================================
# PULIDO DE MOVIMIENTO: transiciones, aterrizaje, squash & stretch y giros
# ==========================================================

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var suelo := is_on_floor()
	if suelo and not _en_suelo_prev and not is_dead and not levitando:
		_al_aterrizar(_vel_y_aire)
	if not suelo:
		_vel_y_aire = velocity.y
	_en_suelo_prev = suelo
	_aterrizando = maxf(_aterrizando - delta, 0.0)
	_aplicar_squash(delta)

func perform_jump() -> void:
	super.perform_jump()
	_aterrizando = 0.0
	_squash = Vector2(-squash_fuerza, squash_fuerza)   # se estira al despegar

func _al_aterrizar(vel_caida: float) -> void:
	var k := clampf(vel_caida / 600.0, 0.0, 1.0)
	if k < 0.15:
		return
	_squash = Vector2(squash_fuerza, -squash_fuerza) * k   # se aplasta al caer
	if _polvo:
		_polvo.amount = 6 + int(6.0 * k)
		_polvo.restart()
	if vel_caida >= aterrizaje_min_vel and not is_action_busy():
		_aterrizando = DURACION_ATERRIZAJE

func _aplicar_squash(delta: float) -> void:
	if not animated_sprite:
		return
	_squash = _squash.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	var esc := _escala_base * (Vector2.ONE + _squash)
	animated_sprite.scale = esc
	# los pies quedan en su sitio: solo cambia lo que hay por encima
	animated_sprite.position.y = _pos_base.y + PIES_PX * (_escala_base.y - esc.y)

## Giro: si la entrada va contra la velocidad en el suelo, frena y arranca antes.
func get_acceleration() -> float:
	var a := super.get_acceleration()
	var dir := Input.get_axis("ui_left", "ui_right")
	if is_on_floor() and not is_zero_approx(dir) and absf(velocity.x) > 10.0 and signf(dir) != signf(velocity.x):
		a *= giro_multiplicador
	return a

func play_action_anim(anim_name: String) -> float:
	if animated_sprite:
		animated_sprite.speed_scale = 1.0
	_aterrizando = 0.0
	return super.play_action_anim(anim_name)

## Salto (una vez) → caída (bucle) → aterrizaje → idle/correr, con la carrera al ritmo de la velocidad real.
func update_animations(direction: float) -> void:
	if not animated_sprite or is_action_busy() or is_taunting or is_dead:
		return
	if not is_on_floor():
		animated_sprite.speed_scale = 1.0
		if velocity.y < -60.0 and animated_sprite.animation == "jump":
			return   # el salto se reproduce una vez y se queda en su último fotograma
		if velocity.y < -60.0 and _salto_cortable:
			play_anim_if_exists("jump")
		else:
			play_anim_if_exists("fall")
		return
	if _aterrizando > 0.0 and is_zero_approx(direction):
		if animated_sprite.animation != "aterrizaje":
			animated_sprite.speed_scale = 1.0
			animated_sprite.play("aterrizaje")
		return
	if not is_zero_approx(direction) or absf(velocity.x) > 25.0:
		play_anim_if_exists("walk")
		animated_sprite.speed_scale = clampf(absf(velocity.x) / max_speed, 0.6, 1.25)
	else:
		animated_sprite.speed_scale = 1.0
		play_anim_if_exists("idle")

func _crear_polvo() -> void:
	_polvo = CPUParticles2D.new()
	_polvo.emitting = false
	_polvo.one_shot = true
	_polvo.explosiveness = 0.9
	_polvo.lifetime = 0.35
	_polvo.amount = 10
	_polvo.position = Vector2(_pos_base.x, _pos_base.y + PIES_PX * _escala_base.y)
	_polvo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_polvo.emission_rect_extents = Vector2(14, 1)
	_polvo.direction = Vector2(0, -1)
	_polvo.spread = 70.0
	_polvo.gravity = Vector2(0, 120)
	_polvo.initial_velocity_min = 25.0
	_polvo.initial_velocity_max = 60.0
	_polvo.scale_amount_min = 2.0
	_polvo.scale_amount_max = 3.0
	_polvo.color = Color(0.75, 0.82, 0.95, 0.55)
	add_child(_polvo)

## Sustituye las mecánicas genéricas de PersonajeBase por las de Vespera, copiando su configuración.
func _configurar_componentes_vespera() -> void:
	var contenedor: Node = get_node_or_null("Componentes")
	for i in range(componentes_mecanicas.size()):
		var comp = componentes_mecanicas[i]
		var guion := _guion_vespera_para(comp)
		if guion == null or comp.get_script() == guion:
			continue
		var nuevo = guion.new()
		nuevo.name = NOMBRES_COMPONENTE[guion]
		nuevo.action_name = comp.action_name
		nuevo.anim_name = comp.anim_name
		if comp is MecanicaAtaque:
			nuevo.bloquear_movimiento = comp.bloquear_movimiento
		elif comp is MecanicaDash:
			nuevo.dash_speed = comp.dash_speed
			nuevo.dash_duration = comp.dash_duration
		comp.queue_free()
		(contenedor if contenedor else self).add_child(nuevo)
		componentes_mecanicas[i] = nuevo

## Qué script de Vespera sustituye a esta mecánica (null = se queda como está).
func _guion_vespera_para(comp: Node) -> Script:
	if comp is MecanicaAtaque:
		return MecanicaAtaqueVesperaScript
	if comp is MecanicaDash:
		return MecanicaDashVesperaScript
	if comp is MecanicaHabilidad:
		if comp.action_name == "habilidad_1" or comp.anim_name == "habilidad1" or comp.name == "MecanicaHabilidad1":
			return MecanicaHabilidad1VesperaScript
		if comp.action_name == "habilidad_definitiva" or comp.name == "MecanicaDefinitiva":
			return MecanicaDefinitivaVesperaScript
	return null
