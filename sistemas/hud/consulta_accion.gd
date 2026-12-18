class_name ConsultaAccion
extends RefCounted
## Lee del jugador el enfriamiento restante de una accion (0 = lista, 1 = recien usada).

static func fraccion(nodo: Node, accion: String) -> float:
	var j := nodo.get_tree().get_first_node_in_group("player") as PersonajeBase
	if j == null:
		return 0.0
	for m in j.componentes_mecanicas:
		if is_instance_valid(m) and m.action_name == accion:
			return m.fraccion_enfriamiento()
	return 0.0
