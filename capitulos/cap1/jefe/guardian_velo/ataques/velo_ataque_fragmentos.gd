class_name VeloAtaqueFragmentos
extends VeloModulo
## Lluvia de fragmentos: el primero cae sobre Vespera y el resto alrededor.


func lanzar(cantidad: int, g: int) -> bool:
	var xs := _posiciones(cantidad)
	j.anim.cargar(0.6)                     # alza la guadaña (o las manos) y convoca los fragmentos
	j.efectos.energia_pulso(0.8)
	for i in xs.size():
		var x := xs[i]
		var f: FragmentoCaida = VeloConst.ESC_FRAGMENTO.instantiate()
		j._ataques.add_child(f)
		f.global_position = Vector2(x, _y_impacto(x) if i == 0 else j._suelo_y)
		f.configurar(0.8, j.dano_fragmento)
		if not await espera(0.17, g): return false
	if not await espera(1.2, g): return false
	j.anim.soltar(0.5)
	return true


func _posiciones(cantidad: int) -> Array[float]:
	var xs: Array[float] = []
	var jx := j.jugador.global_position.x if j.jugador and is_instance_valid(j.jugador) else j.global_position.x - 150.0
	xs.append(clampf(jx, j.arena_izq + 20.0, j.arena_der - 20.0))
	var intentos := 0
	while xs.size() < cantidad and intentos < 60:
		intentos += 1
		var x := clampf(jx + randf_range(-170.0, 170.0), j.arena_izq + 20.0, j.arena_der - 20.0)
		var libre := true
		for o in xs:
			if absf(o - x) < 34.0:
				libre = false
		if libre:
			xs.append(x)
	return xs


## Y donde cae el fragmento dirigido a Vespera: la superficie de la repisa de luz si ella está encima.
func _y_impacto(x: float) -> float:
	if j.jugador == null or not is_instance_valid(j.jugador):
		return j._suelo_y
	var pl := j.get_tree().get_first_node_in_group("plataformas_jefe") as PlataformasLuz
	if pl == null:
		return j._suelo_y
	return pl.superficie_en(x, j.jugador.global_position.y, j._suelo_y)
