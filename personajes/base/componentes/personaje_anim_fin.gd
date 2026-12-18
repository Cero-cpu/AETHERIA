class_name PersonajeAnimFin
extends RefCounted
## Qué hacer cuando termina o repite una animación de acción.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func procesar() -> void:
	var spr := p.animated_sprite
	if not spr:
		return
	var anim := String(spr.animation)
	if anim == p.anim_taunt or anim in p.anim_taunt_fallbacks:
		p.taunt.finalizar()
		return
	var acciones := ["ataquebasico", "ataquebasico1", "ataquebasico2", "habilidad1", "habilidad2", "definitiva", "ult",
			"habilidad_definitiva", "dash", "hit"]
	if anim in acciones or anim.begins_with("ataquebasico"):
		p.is_attacking = false
		p.is_using_skill = false
		p.is_dashing = false
		p.is_hit = false
		for comp in p.componentes_mecanicas:
			if not comp.esta_activa():
				continue
			if comp.has_method("finalizar_dash"):
				comp.call("finalizar_dash")
			elif comp.has_method("finalizar_ataque"):
				comp.call("finalizar_ataque")
			elif comp.has_method("finalizar_habilidad"):
				comp.call("finalizar_habilidad")
