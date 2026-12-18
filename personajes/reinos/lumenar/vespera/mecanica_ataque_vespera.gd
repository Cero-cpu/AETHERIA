class_name MecanicaAtaqueVespera
extends MecanicaAtaque

## Ataque básico de Vespera: alterna "ataquebasico1" y "ataquebasico2" en cada clic y lanza
## la bola de energía en su fotograma. Búfer de combo y reinicio si pasa el tiempo sin atacar.

const ProyectilVesperaScene = preload("res://personajes/reinos/lumenar/vespera/proyectil_vespera.tscn")

@export_category("Configuración Ataque Vespera")
@export var escena_proyectil: PackedScene = ProyectilVesperaScene
@export var offset_disparo: Vector2 = Vector2(25.0, 2.0)
## Sacudida de cámara muy leve al lanzar (0 = ninguna).
@export_range(0.0, 0.3, 0.01) var sacudida_disparo: float = 0.04

## PRUEBA de velocidad de ataque (1.0 = normal). Revertir: dejar en 1.0. Revertir: 1.0.
@export_range(0.5, 3.0, 0.05) var velocidad_ataque: float = 1.6

@export var delay_disparo_1: float = 0.14 # sale con el empujón de la palma (fotograma 3 de ataquebasico1)
@export var delay_disparo_2: float = 0.15 # sale al extender el brazo (fotograma 3 de ataquebasico2)

# Tras lanzar la bola, el resto de la animación es solo recuperación: se puede cancelar con un dash.
var _disparado := false

func puede_ejecutar() -> bool:
	if is_attacking:
		combo_buffered = true  # clic durante el ataque: queda en el búfer
		return false
	return super.puede_ejecutar()


func ejecutar_mecanica() -> void:
	if not puede_ejecutar():
		return
	is_attacking = true
	combo_buffered = false
	_disparado = false
	_notificar()
	if not personaje:
		return
	var primero := paso_combo == 1
	var delay := (delay_disparo_1 if primero else delay_disparo_2) / velocidad_ataque
	action_timer = VesperaAtaqueAnim.reproducir(personaje, primero, velocidad_ataque)
	paso_combo = 2 if primero else 1
	timer_reset = tiempo_reset_combo
	var tree := personaje.get_tree()
	if tree:
		tree.create_timer(delay, false).timeout.connect(_instanciar_proyectil)


func procesar_mecanica(delta: float) -> void:
	if is_attacking:
		action_timer -= delta
		if action_timer <= 0.0:
			finalizar_ataque()
	elif timer_reset > 0.0:
		timer_reset -= delta
		if timer_reset <= 0.0:
			paso_combo = 1


## Vespera se queda fija mientras dispara (frena en seco; puede girar, no desplazarse).
func bloquea_movimiento() -> bool:
	return is_attacking


func puede_cancelarse_con_dash() -> bool:
	return is_attacking and _disparado


## Corta la recuperación del ataque (no encadena combo) para que el dash salga al instante.
func cancelar_por_dash() -> void:
	combo_buffered = false
	action_timer = 0.0
	_cerrar_ataque()


## Si hubo clic durante el ataque, encadena de inmediato el siguiente paso del combo.
func finalizar_ataque() -> void:
	var encadenar := combo_buffered
	combo_buffered = false
	_cerrar_ataque(not encadenar)
	if encadenar:
		ejecutar_mecanica()


func _cerrar_ataque(reiniciar_timer: bool = true) -> void:
	is_attacking = false
	if personaje:
		personaje.is_attacking = false
		if personaje.animated_sprite:
			personaje.animated_sprite.speed_scale = 1.0
	if reiniciar_timer:
		timer_reset = tiempo_reset_combo


func _instanciar_proyectil() -> void:
	# Se crea al disparar: los @export pueden cambiar en el editor o en pruebas.
	var disparo := VesperaAtaqueDisparo.new(personaje, escena_proyectil, offset_disparo, sacudida_disparo)
	if disparo.disparar():
		_disparado = true
