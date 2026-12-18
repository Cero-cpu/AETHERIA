class_name MecanicaHabilidad1Vespera
extends MecanicaHabilidad

# ==============================================================================
# MECÁNICA DE HABILIDAD 1 (CHASQUIDO TEMPORAL) - VESPERA
# Ejecuta la animación "habilidad1" (chasquido de dedos) y despliega una
# onda de distorsión y parálisis del tiempo con desaturación cromática y
# resplandor arcano. Paraliza (stun) a todos los enemigos dentro del rango
# y congela todos los proyectiles enemigos en el aire.
# ==============================================================================

@export_category("Configuración Chasquido Temporal")
@export var delay_chasquido: float = 0.25 # Momento exacto del chasquido en la animación
@export var frame_chasquido: int = 4 # Cuadro de "habilidad1" donde chascan los dedos
@export var duracion_onda: float = 0.6 # Duración de la expansión de la onda temporal
@export var desaturacion_tiempo: float = 0.85

@export_category("Cooldown")
@export var cooldown_habilidad: float = 4.0 # Segundos entre usos

@export_category("Configuración Parálisis / Stun")
@export var radio_stun: float = 280.0 # Radio en píxeles del área de parálisis
@export var duracion_stun: float = 1.0 # Duración del stun en segundos

var overlay: VesperaHabilidad1Overlay
var proyectiles: VesperaHabilidad1Proyectiles
var efectos: VesperaHabilidad1Efectos
var _cooldown_hasta_ms: int = 0


func _ready() -> void:
	super._ready()
	overlay = VesperaHabilidad1Overlay.new(self)
	proyectiles = VesperaHabilidad1Proyectiles.new(self)
	efectos = VesperaHabilidad1Efectos.new(self)

func ejecutar_mecanica() -> void:
	if not puede_ejecutar():
		return
	if Time.get_ticks_msec() < _cooldown_hasta_ms:
		return
	_cooldown_hasta_ms = Time.get_ticks_msec() + int(cooldown_habilidad * 1000.0)

	is_using_skill = true
	_notificar()
	if personaje:
		personaje.is_using_skill = true
		if personaje.has_method("reproducir_sonido_habilidad"):
			personaje.reproducir_sonido_habilidad()
		var anim = _determinar_animacion()
		action_timer = personaje.play_action_anim(anim)

		# Calcular la sincronización al final de la animación (13 FPS)
		var delay_efecto: float = action_timer
		if personaje.animated_sprite and personaje.animated_sprite.sprite_frames:
			if personaje.animated_sprite.sprite_frames.has_animation(anim):
				var count = personaje.animated_sprite.sprite_frames.get_frame_count(anim)
				var fps = personaje.animated_sprite.sprite_frames.get_animation_speed(anim)
				if fps > 0.0 and count > 0:
					# Disparar en el cuadro del chasquido (la chispa en los dedos)
					var f := mini(frame_chasquido, count - 1)
					var t := 0.0
					for i in f:
						t += personaje.animated_sprite.sprite_frames.get_frame_duration(anim, i)
					delay_efecto = t / fps

		# Programar la activación del efecto visual del chasquido justo al final de la animación
		var tree = personaje.get_tree()
		if tree:
			tree.create_timer(delay_efecto, false).timeout.connect(_activar_chasquido_temporal)

func _activar_chasquido_temporal() -> void:
	if not is_instance_valid(personaje) or personaje.is_dead or personaje.is_hit:
		return

	overlay.crear()
	overlay.animar()
	efectos.aplicar_stun_en_rango()
	proyectiles.congelar_en_rango()
	efectos.invocar_sello_astral()


func fraccion_enfriamiento() -> float:
	var resta := float(_cooldown_hasta_ms - Time.get_ticks_msec()) / 1000.0
	return clampf(resta / maxf(cooldown_habilidad, 0.01), 0.0, 1.0)

func finalizar_habilidad() -> void:
	super.finalizar_habilidad()


func _exit_tree() -> void:
	overlay.limpiar()
	# Descongelar proyectiles si Vespera sale de la escena
	proyectiles.descongelar_todos()
