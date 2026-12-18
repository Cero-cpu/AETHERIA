class_name MecanicaAtaqueRaija
extends MecanicaAtaque

# ==========================================================
# MECÁNICA DE ATAQUE BÁSICO MELEE DE RAIJA CON SHADER ELEMENTAL
# Ataques rápidos cuerpo a cuerpo con búfer de entrada (combo_buffered),
# ventana de cancelación para encadenamiento fluido, micro-impulso hacia adelante
# y ShaderMaterial procedural de luz radiante/rayos en los sprites de ataque.
# ==========================================================

@export_category("Configuración Melee Raija")
@export var impulso_ataque: float = 80.0
@export var cancel_window_time: float = 0.25

var visual := RaijaAtaqueVisual.new()
var duracion_anim_total: float = 0.5

func _ready() -> void:
	super._ready()
	bloquear_movimiento = false # Raija ataca sin congelarse en el sitio

func puede_ejecutar() -> bool:
	if is_attacking:
		combo_buffered = true
		return false
	if not enabled or not personaje:
		return false
	if personaje.is_dashing or personaje.is_using_skill or personaje.is_hit:
		return false
	return true

func ejecutar_mecanica() -> void:
	if is_attacking:
		combo_buffered = true
		return

	if not puede_ejecutar():
		return

	is_attacking = true
	combo_buffered = false

	if personaje:
		personaje.is_attacking = true
		var anim_a_reproducir = anim_name if paso_combo == 1 else anim_combo
		if personaje.animated_sprite and personaje.animated_sprite.sprite_frames:
			if not personaje.animated_sprite.sprite_frames.has_animation(anim_a_reproducir):
				if personaje.animated_sprite.sprite_frames.has_animation(anim_name):
					anim_a_reproducir = anim_name
				elif personaje.animated_sprite.sprite_frames.has_animation("ataquebasico"):
					anim_a_reproducir = "ataquebasico"
		action_timer = personaje.play_action_anim(anim_a_reproducir)
		duracion_anim_total = maxf(action_timer, 0.01)

		RaijaOndaCorte.lanzar(personaje, paso_combo == 2)

		paso_combo = 2 if paso_combo == 1 else 1
		timer_reset = tiempo_reset_combo

		visual.asegurar(personaje)
		visual.iniciar(personaje.facing_direction)

		# Micro-impulso frontal para dar sensación de golpe melee impactante
		var dir = personaje.facing_direction
		personaje.velocity.x += dir * impulso_ataque

func procesar_mecanica(delta: float) -> void:
	if not is_attacking:
		visual.desvanecer(delta)
		if timer_reset > 0.0:
			timer_reset -= delta
			if timer_reset <= 0.0:
				paso_combo = 1
		return

	action_timer -= delta
	visual.avanzar(1.0 - clampf(action_timer / duracion_anim_total, 0.0, 1.0), delta)

	# Encadenar de inmediato si hay ataque en búfer y se alcanza la ventana de cancelación
	if (combo_buffered and action_timer <= cancel_window_time) or action_timer <= 0.0:
		finalizar_ataque()

func finalizar_ataque() -> void:
	super.finalizar_ataque()
	if not combo_buffered:
		visual.apagar()
