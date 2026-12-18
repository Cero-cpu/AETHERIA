class_name PersonajeVida
extends RefCounted
## Vida, daño, curación, reaparición y muerte del PersonajeBase.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func recibir_dano(cantidad: float, origen: Vector2) -> void:
	if p.is_dead or p.invulnerable or p._invuln_golpe or p.is_dashing:
		return
	p.vida_actual = maxf(0.0, p.vida_actual - cantidad)
	p.vida_cambiada.emit(p.vida_actual, p.vida_maxima)
	p.dano_recibido.emit(cantidad, p.vida_actual)
	Juice.golpe_recibido(p)
	if p.vida_actual <= 0.0:
		p.morir()
	else:
		p.recibir_hit(cantidad)
		p.golpe.aplicar_knockback(origen)
		p.golpe.iniciar_invulnerabilidad()


func curar(cantidad: float) -> void:
	if p.is_dead:
		return
	p.vida_actual = minf(p.vida_maxima, p.vida_actual + cantidad)
	p.vida_cambiada.emit(p.vida_actual, p.vida_maxima)


func revivir(pos: Vector2) -> void:
	p.is_dead = false
	p.is_hit = false
	p._hit_timer = 0.0
	p.vida_actual = p.vida_maxima
	p.vida_cambiada.emit(p.vida_actual, p.vida_maxima)
	p.global_position = pos
	p.velocity = Vector2.ZERO
	if p.animated_sprite:
		p.animated_sprite.play()      # morir() puede haberlo pausado
	p.play_anim_if_exists("idle")
	p.golpe.iniciar_invulnerabilidad()


func recibir_hit() -> void:
	if p.is_dead:
		return
	if p.is_taunting:
		p.cancelar_taunt()
	p.tiempo_inactividad = 0.0
	p.taunt_ejecutado = false
	p.is_hit = true
	p.is_attacking = false
	p.is_dashing = false
	p.is_using_skill = false
	p.reproducir_sonido_recibir_dano()
	p._hit_timer = minf(p.play_action_anim("hit"), 0.4)


func morir() -> void:
	if p.is_dead:
		return
	p.mecanicas.cancelar_todas()
	p.is_dead = true
	p.is_attacking = false
	p.is_dashing = false
	p.is_using_skill = false
	p.is_hit = false
	p.is_taunting = false
	p.velocity.x = 0.0
	p.reproducir_sonido_morir()
	p.personaje_murio.emit()
	for anim in ["dead", "muerte", "morir"]:
		if p.play_anim_if_exists(anim):
			return
	p.play_anim_if_exists("hit")
	# "hit" es un bucle: congelar al terminar la primera pasada
	var spr := p.animated_sprite
	if spr and spr.animation == "hit":
		spr.animation_looped.connect(spr.pause, CONNECT_ONE_SHOT)
