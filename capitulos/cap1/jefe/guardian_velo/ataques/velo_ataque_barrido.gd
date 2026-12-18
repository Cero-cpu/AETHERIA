class_name VeloAtaqueBarrido
extends VeloModulo
## Barrido de alabarda (alto o bajo) con aviso previo.


func lanzar(alto: bool, g: int) -> bool:
	var dir := j.ataques.dir_al_jugador()
	var b: Barrido = VeloConst.ESC_BARRIDO.instantiate()
	j._ataques.add_child(b)
	b.global_position = Vector2(j.global_position.x + dir * 40.0, j._suelo_y)
	b.configurar(alto, j.arena_izq - 10.0 if dir < 0.0 else j.arena_der + 10.0, 0.8, 0.45, j.dano_barrido)
	j.anim.cargar(0.75, "barrido")         # aviso: echa la alabarda atrás
	if not await espera(0.8, g): return false
	j.anim.golpe(0.15)                     # barrido: la alabarda cruza por delante
	j.efectos.sacudir(3.0, 0.45)
	j.efectos.flash(0.4)
	if not await espera(0.65, g): return false
	j.anim.soltar(0.4)
	return true
