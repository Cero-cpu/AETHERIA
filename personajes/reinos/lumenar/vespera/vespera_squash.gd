class_name VesperaSquash
extends RefCounted
## Squash & stretch del sprite con los pies fijos en el suelo.

var v: Vespera
var escala_base := Vector2.ONE
var pos_base := Vector2.ZERO
var deformacion := Vector2.ZERO


func _init(dueno: Vespera) -> void:
	v = dueno


func iniciar() -> void:
	if v.animated_sprite:
		escala_base = v.animated_sprite.scale
		pos_base = v.animated_sprite.position


## Se estira al despegar.
func estirar() -> void:
	deformacion = Vector2(-v.squash_fuerza, v.squash_fuerza)


## Se aplasta al caer; k = intensidad (0..1).
func aplastar(k: float) -> void:
	deformacion = Vector2(v.squash_fuerza, -v.squash_fuerza) * k


func aplicar(delta: float) -> void:
	var spr := v.animated_sprite
	if not spr:
		return
	deformacion = deformacion.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	var esc := escala_base * (Vector2.ONE + deformacion)
	spr.scale = esc
	# los pies quedan en su sitio: solo cambia lo que hay por encima
	spr.position.y = pos_base.y + Vespera.PIES_PX * (escala_base.y - esc.y)
