class_name VesperaAterrizaje
extends RefCounted
## Detecta el aterrizaje y dispara squash, polvo y la animación de aterrizaje.

const DURACION := 3.0 / 18.0

var v: Vespera
var en_suelo_prev := true
var vel_y_aire := 0.0
var restante := 0.0


func _init(dueno: Vespera) -> void:
	v = dueno


func procesar(delta: float) -> void:
	var suelo := v.is_on_floor()
	if suelo and not en_suelo_prev and not v.is_dead and not v.levitando:
		al_aterrizar(vel_y_aire)
	if not suelo:
		vel_y_aire = v.velocity.y
	en_suelo_prev = suelo
	restante = maxf(restante - delta, 0.0)
	v.squash.aplicar(delta)


func al_aterrizar(vel_caida: float) -> void:
	var k := clampf(vel_caida / 600.0, 0.0, 1.0)
	if k < 0.15:
		return
	v.squash.aplastar(k)
	v.polvo.emitir(k)
	if vel_caida >= v.aterrizaje_min_vel and not v.is_action_busy():
		restante = DURACION
