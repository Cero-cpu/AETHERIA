class_name VesperaHabilidad1Proyectiles
extends RefCounted
## Congela proyectiles enemigos en el radio del chasquido y los libera después.

var m: MecanicaHabilidad1Vespera
var _congelados: Array = []


func _init(mecanica: MecanicaHabilidad1Vespera) -> void:
	m = mecanica


func congelar_en_rango() -> void:
	var personaje = m.personaje
	if not is_instance_valid(personaje):
		return

	var tree = personaje.get_tree()
	if not tree:
		return

	var pos_centro = personaje.global_position
	var rango_sq = m.radio_stun * m.radio_stun

	# Buscar por grupo "proyectiles_enemigos"
	var proyectiles = tree.get_nodes_in_group("proyectiles_enemigos")

	# También genéricos (futuros enemigos sin grupo propio)
	var proyectiles_genericos = tree.get_nodes_in_group("proyectiles")
	for p in proyectiles_genericos:
		if p not in proyectiles:
			proyectiles.append(p)

	for proyectil in proyectiles:
		if not is_instance_valid(proyectil):
			continue
		# No congelar proyectiles propios del jugador
		if proyectil.is_in_group("jugador") or proyectil is ProyectilVespera:
			continue
		if proyectil.owner is PersonajeBase:
			continue

		var dist_sq = pos_centro.distance_squared_to(proyectil.global_position)
		if dist_sq <= rango_sq:
			if proyectil in _congelados:
				continue
			VesperaHabilidad1Congelacion.congelar(proyectil)
			_congelados.append(proyectil)

	# Programar descongelamiento
	if _congelados.size() > 0:
		var timer_desc = tree.create_timer(m.duracion_stun, false)
		timer_desc.timeout.connect(descongelar_todos)


func descongelar_todos() -> void:
	for proyectil in _congelados:
		VesperaHabilidad1Congelacion.descongelar(proyectil)
	_congelados.clear()
