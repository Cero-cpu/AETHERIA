class_name VeloAtaques
extends VeloModulo
## Bucle de ataques del Guardián y la onda de suelo; fragmentos, barrido y orbes viven en sus módulos.

var fragmentos: VeloAtaqueFragmentos
var barrido: VeloAtaqueBarrido
var orbes: VeloAtaqueOrbes


func _init(dueno: GuardianVelo) -> void:
	super(dueno)
	fragmentos = VeloAtaqueFragmentos.new(dueno)
	barrido = VeloAtaqueBarrido.new(dueno)
	orbes = VeloAtaqueOrbes.new(dueno)


func bucle(g: int, factor_pausa: float) -> void:
	var n := 0
	var orden := ["onda", "fragmentos", "barrido"]
	while valido(g):
		var tipo: String = orden[n % 3]
		n += 1
		if n % 3 == 0:
			orden.shuffle()
		match tipo:
			"onda":
				if not await onda(2, g): return
			"fragmentos":
				if not await fragmentos.lanzar(5 if j.fase == 2 else 6, g): return
			"barrido":   # en la forma mágica ya no tiene guadaña: orbes de luz
				if j._forma == 2:
					if not await orbes.lanzar(g): return
				elif not await barrido.lanzar(randf() < 0.5, g): return
		if not await espera(1.3 * factor_pausa, g): return


func dir_al_jugador() -> float:
	if j.jugador and is_instance_valid(j.jugador):
		var dx := j.jugador.global_position.x - j.global_position.x
		if absf(dx) > 8.0:
			return signf(dx)
	return -1.0


func onda(cantidad: int, g: int) -> bool:
	for i in cantidad:
		var dir := dir_al_jugador()
		var o: OndaSuelo = VeloConst.ESC_ONDA.instantiate()
		j._ataques.add_child(o)
		o.global_position = Vector2(j.global_position.x + dir * 60.0, j._suelo_y)
		o.configurar(dir, 0.7, 175.0, j.dano_onda, j.arena_izq, j.arena_der)
		Audio.sfx("jefe_onda")
		j.anim.cargar(0.6, "magia" if j._forma == 2 else "golpe_suelo")
		if not await espera(0.7, g): return false
		j.anim.golpe(0.12)                 # la lanza baja y suelta la onda
		Audio.sfx("jefe_impacto", -6.0)
		j.efectos.sacudir(2.0, 0.2)
		j.efectos.flash(0.3)
		j.anim.soltar(0.45)
		if not await espera(0.55, g): return false
	return true
