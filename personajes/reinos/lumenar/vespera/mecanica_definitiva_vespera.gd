class_name MecanicaDefinitivaVespera
extends MecanicaHabilidad
## Definitiva de Vespera: elevación, aura, Dominio de la Noche, ráfaga dual y daño en área (módulos vespera_definitiva_*.gd).

@export_category("Configuración Aura Definitiva Vespera")
@export var intensidad_maxima: float = 2.2
@export var grosor_aura_maximo: float = 4.0
@export var destellos_maximos: float = 1.5
@export var intervalo_estela_fantasma: float = 0.12

@export_category("Configuración Levitación y Ascenso")
@export var elevar_personaje: bool = true
@export var altura_elevacion: float = 75.0 # Elevación alta y majestuosa en píxeles
@export var duracion_elevacion: float = 1.38 # Ascenso hasta la liberación (cuadro 15 @ 11 fps ≈ 1.36 s)

@export_category("Configuración Dominio de la Noche")
@export var intensidad_oscuridad_noche: float = 0.72

@export_category("Configuración Daño e Impacto Dual")
@export var dano_definitiva: float = 60.0
@export var radio_impacto_ancho: float = 420.0
@export var radio_impacto_alto: float = 220.0

var aura: VesperaDefinitivaAura
var noche: VesperaDefinitivaNoche
var ataque: VesperaDefinitivaAtaque
var eco: VesperaDefinitivaEco
var elevacion: VesperaDefinitivaElevacion

var tiempo_transcurrido: float = 0.0
var duracion_definitiva_total: float = 2.125
var timer_fantasma: float = 0.0
var ataque_ejecutado: bool = false


func _ready() -> void:
	super._ready()
	anim_name = "definitiva"
	anim_fallbacks = ["habilidad_definitiva", "ult", "habilidad2"]
	bloquear_movimiento = true
	aura = VesperaDefinitivaAura.new(self)
	noche = VesperaDefinitivaNoche.new(self)
	ataque = VesperaDefinitivaAtaque.new(self)
	eco = VesperaDefinitivaEco.new(self)
	elevacion = VesperaDefinitivaElevacion.new(self)
	aura.crear_material()


func ejecutar_mecanica() -> void:
	if not puede_ejecutar():
		return

	super.ejecutar_mecanica()

	if personaje and personaje.animated_sprite:
		aura.encender()
		tiempo_transcurrido = 0.0
		timer_fantasma = 0.0
		ataque_ejecutado = false
		duracion_definitiva_total = max(action_timer, 2.125)

		aura.iniciar_parametros()
		noche.activar()
		elevacion.elevar()
		var tree = personaje.get_tree()
		if tree:
			aura.animar_carga(duracion_definitiva_total)
			# Ráfaga de ataque dual por shader en ambos brazos (cuadro 15 @ 11 fps)
			tree.create_timer(duracion_elevacion, false).timeout.connect(ataque.desplegar)


func procesar_mecanica(delta: float) -> void:
	if not is_using_skill or not personaje:
		return

	super.procesar_mecanica(delta)

	tiempo_transcurrido += delta
	var progreso: float = clamp(tiempo_transcurrido / max(duracion_definitiva_total, 0.01), 0.0, 1.0)

	elevacion.flotar(tiempo_transcurrido)
	aura.material.set_shader_parameter("progreso_ult", progreso)

	noche.actualizar_centro()
	timer_fantasma -= delta
	if timer_fantasma <= 0.0:
		timer_fantasma = intervalo_estela_fantasma
		eco.generar(progreso)


## La definitiva no tiene enfriamiento: el anillo solo se vacía mientras se ejecuta.
func fraccion_enfriamiento() -> float:
	if not is_using_skill:
		return 0.0
	return 1.0 - clampf(tiempo_transcurrido / maxf(duracion_definitiva_total, 0.01), 0.0, 1.0)


func finalizar_habilidad() -> void:
	noche.desvanecer()
	aura.apagar()
	super.finalizar_habilidad()


func _exit_tree() -> void:
	if noche:
		noche.limpiar()
