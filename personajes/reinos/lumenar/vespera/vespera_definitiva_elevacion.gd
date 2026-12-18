class_name VesperaDefinitivaElevacion
extends RefCounted
## Ascenso lento hasta la liberación y flotación mística durante la definitiva.

var m: MecanicaDefinitivaVespera


func _init(mecanica: MecanicaDefinitivaVespera) -> void:
	m = mecanica


func elevar() -> void:
	if not m.elevar_personaje:
		return
	var p = m.personaje
	p.velocity = Vector2.ZERO
	var pos_objetivo_y = p.global_position.y - m.altura_elevacion
	if p.get_tree():
		var tween_elev = p.create_tween()
		tween_elev.tween_property(p, "global_position:y", pos_objetivo_y,
			m.duracion_elevacion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func flotar(t: float) -> void:
	if m.elevar_personaje:
		m.personaje.velocity.y = sin(t * 6.0) * 4.0
