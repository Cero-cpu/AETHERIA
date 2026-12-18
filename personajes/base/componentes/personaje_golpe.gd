class_name PersonajeGolpe
extends RefCounted
## Retroceso e invulnerabilidad con parpadeo tras recibir un golpe.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


## Empuja al personaje lejos del origen del golpe (o hacia atrás si no hay origen).
func aplicar_knockback(origen: Vector2) -> void:
	if p.knockback_fuerza <= 0.0:
		return
	var dir := signf(p.global_position.x - origen.x) if origen != Vector2.ZERO else -p.facing_direction
	if is_zero_approx(dir):
		dir = -p.facing_direction
	p.velocity = Vector2(dir * p.knockback_fuerza, -p.knockback_vertical)
	p._knockback_t = p.knockback_duracion


func iniciar_invulnerabilidad() -> void:
	if p.tiempo_invulnerable_tras_golpe <= 0.0 or not p.is_inside_tree():
		return
	p._invuln_golpe = true
	if p._tween_parpadeo and p._tween_parpadeo.is_valid():
		p._tween_parpadeo.kill()
	var spr: CanvasItem = p
	if p.animated_sprite:
		spr = p.animated_sprite
	var pasos := maxi(1, int(p.tiempo_invulnerable_tras_golpe / 0.1))
	p._tween_parpadeo = p.create_tween()
	for i in pasos:
		p._tween_parpadeo.tween_property(spr, "modulate:a", 0.35, 0.05)
		p._tween_parpadeo.tween_property(spr, "modulate:a", 1.0, 0.05)
	p._tween_parpadeo.finished.connect(func():
		p._invuln_golpe = false
		if is_instance_valid(spr):
			spr.modulate.a = 1.0)
