class_name VesperaHabilidad1Efectos
extends RefCounted
## Efectos de juego del chasquido: stun a enemigos y Sello Astral en el suelo.

var m: MecanicaHabilidad1Vespera


func _init(mecanica: MecanicaHabilidad1Vespera) -> void:
	m = mecanica


func aplicar_stun_en_rango() -> void:
	var personaje = m.personaje
	if not is_instance_valid(personaje):
		return

	var tree = personaje.get_tree()
	if not tree:
		return

	var pos_centro = personaje.global_position
	var rango_sq = m.radio_stun * m.radio_stun

	var enemigos = tree.get_nodes_in_group("enemigos")
	for enemigo in enemigos:
		if not is_instance_valid(enemigo) or enemigo == personaje:
			continue

		var dist_sq = pos_centro.distance_squared_to(enemigo.global_position)
		if dist_sq <= rango_sq:
			if enemigo.has_method("aplicar_stun"):
				enemigo.aplicar_stun(m.duracion_stun)


## Sello Astral: zona de control de área en el suelo delante de Vespera.
func invocar_sello_astral() -> void:
	var personaje = m.personaje
	if not is_instance_valid(personaje):
		return
	var dir_x: float = 1.0 if personaje.facing_direction >= 0.0 else -1.0
	var pos: Vector2 = personaje.global_position + Vector2(dir_x * 36.0, 0.0)
	# Suelo: raycast hacia abajo desde un poco por encima (cubre salto y escalones)
	var suelo := SelloAstral.proyectar_al_suelo(personaje.get_world_2d(), pos + Vector2(0, -20))
	if suelo != pos + Vector2(0, -20):
		pos = suelo
	var sello := SelloAstral.invocar_en(pos)
	if sello:
		sello.global_position = pos
