class_name VesperaAnimacion
extends RefCounted
## Salto (una vez) → caída (bucle) → aterrizaje → idle/correr, con la carrera al ritmo de la velocidad real.

var v: Vespera


func _init(dueno: Vespera) -> void:
	v = dueno


func actualizar(direction: float) -> void:
	var spr := v.animated_sprite
	if not spr or v.is_action_busy() or v.is_taunting or v.is_dead:
		return
	if not v.is_on_floor():
		spr.speed_scale = 1.0
		if v.velocity.y < -60.0 and spr.animation == "jump":
			return   # el salto se reproduce una vez y se queda en su último fotograma
		if v.velocity.y < -60.0 and v._salto_cortable:
			v.play_anim_if_exists("jump")
		else:
			v.play_anim_if_exists("fall")
		return
	if v.aterrizaje.restante > 0.0 and is_zero_approx(direction):
		if spr.animation != "aterrizaje":
			spr.speed_scale = 1.0
			spr.play("aterrizaje")
		return
	if not is_zero_approx(direction) or absf(v.velocity.x) > 25.0:
		v.play_anim_if_exists("walk")
		spr.speed_scale = clampf(absf(v.velocity.x) / v.max_speed, 0.6, 1.25)
	else:
		spr.speed_scale = 1.0
		v.play_anim_if_exists("idle")
