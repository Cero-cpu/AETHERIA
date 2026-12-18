class_name VeloAtaqueOrbes
extends VeloModulo
## Forma mágica: conjura 3 orbes en las manos; cada uno apunta (línea roja) y sale hacia Vespera.


func lanzar(g: int) -> bool:
	j.anim.cargar(0.5, "magia")
	j.efectos.energia_pulso(0.8)
	if not await espera(0.45, g): return false
	for i in 3:
		var o: OrbeLuz = VeloConst.ESC_ORBE.instantiate()
		j._ataques.add_child(o)
		o.global_position = j.global_position + Vector2(j._lado * (14.0 + 10.0 * i), -122.0 + 14.0 * i)
		o.configurar(j.jugador, 0.55 + 0.25 * i, 210.0, j.dano_orbe, j.arena_izq, j.arena_der)
		if not await espera(0.2, g): return false
	if not await espera(0.6, g): return false
	j.anim.golpe(0.1)                      # suelta el hechizo
	j.efectos.flash(0.35)
	if not await espera(0.7, g): return false
	return true
