class_name MecanicaDashVespera
extends MecanicaDash

# Mini-mecánica de Dash única de Vespera con shader de velocidad/distorsión y estela de fantasmas arcanos

## Brillo morado del shader y estela de fantasmas. Apagado: dash limpio, solo la animación.
@export var efectos_visuales: bool = false

@export var intervalo_fantasma: float = 0.08
## Curva de velocidad: arranca a `curva_inicio` x dash_speed y termina a `curva_fin` x (arranque seco, final suave).
@export_range(0.5, 2.0, 0.05) var curva_inicio: float = 1.3
@export_range(0.2, 1.5, 0.05) var curva_fin: float = 0.7

var fx: VesperaDashFantasma
var timer_fantasma: float = 0.0
var _dur_total: float = 0.01
var _t_dash: float = 0.0

func _ready() -> void:
	super._ready()
	fx = VesperaDashFantasma.new(personaje)

func ejecutar_mecanica() -> void:
	if not puede_ejecutar():
		return

	super.ejecutar_mecanica()
	_dur_total = maxf(dash_timer, 0.01)
	_t_dash = 0.0

	if efectos_visuales:
		fx.aplicar_material()
		timer_fantasma = 0.0
		fx.crear_fantasma()

func procesar_mecanica(delta: float) -> void:
	# El padre baja el cooldown y reinicia los dashes aéreos aunque no haya dash en curso
	var estaba_dashing := is_dashing
	super.procesar_mecanica(delta)
	if is_dashing and personaje:
		_t_dash += delta
		var u := clampf(_t_dash / _dur_total, 0.0, 1.0)
		personaje.velocity.x *= lerpf(curva_inicio, curva_fin, u * u)
	if not estaba_dashing or not personaje or not efectos_visuales:
		return

	# Spawn periódico de fantasmas/afterimages durante el dash
	timer_fantasma -= delta
	if timer_fantasma <= 0.0:
		timer_fantasma = intervalo_fantasma
		fx.crear_fantasma()

## Tiempo (s) que lleva el dash en curso.
func tiempo_en_dash() -> float:
	return _t_dash if is_dashing else 0.0

func finalizar_dash() -> void:
	if efectos_visuales:
		fx.restaurar_material()
	super.finalizar_dash()
