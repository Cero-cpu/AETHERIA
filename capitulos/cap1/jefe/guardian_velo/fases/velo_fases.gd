class_name VeloFases
extends VeloModulo
## Flujo de las fases 1 (supervivencia) y 2 (puntos vulnerables); la 3 y el final cuelgan de aquí.

var fase3: VeloFase3
var convergencia: VeloConvergencia
var cierre: VeloCierre
var transformacion: VeloTransformacion
var puntos: VeloPuntos


func _init(dueno: GuardianVelo) -> void:
	super(dueno)
	fase3 = VeloFase3.new(dueno)
	convergencia = VeloConvergencia.new(dueno)
	cierre = VeloCierre.new(dueno)
	transformacion = VeloTransformacion.new(dueno)
	puntos = VeloPuntos.new(dueno)


func iniciar() -> void:
	var q := PhysicsRayQueryParameters2D.create(j.global_position + Vector2(0, -20), j.global_position + Vector2(0, 80), 1)
	var hit := j.get_world_2d().direct_space_state.intersect_ray(q)
	j._suelo_y = hit.position.y if not hit.is_empty() else j.global_position.y
	j._vida_total = j.vida_por_punto * VeloConst.OFFSETS_PUNTOS.size()
	Hud.mostrar_jefe(j.nombre_jefe, j._vida_total, j._vida_total)
	Audio.musica("jefe", 1.0)
	entrar_fase(1)
	await fase_1()


func jugador_murio() -> void:
	if not vivo():
		return
	j.activo = false
	j._gen += 1
	Hud.ocultar_jefe()


func entrar_fase(n: int) -> void:
	j.fase = n
	j._gen += 1
	j.fase_cambiada.emit(n)


func fase_1() -> void:
	var g := j._gen
	Hud.mostrar_objetivo("Sobrevive: aún no puedes dañarlo. Esquiva sus ataques")
	Hud.mostrar_indicacion("Lo ROJO es peligro: salta o usa DASH para esquivar", "Lo ROJO es peligro: salta o usa DASH para esquivar")
	if not await espera(1.4, g):
		return
	var at := j.ataques
	var alto_en := [false, true, false]
	for ciclo in 3:
		if not await at.onda(1 if ciclo == 0 else 2, g): return
		if not await espera(1.0, g): return
		if not await at.fragmentos.lanzar(4 + ciclo, g): return
		if not await espera(1.0, g): return
		if not await at.barrido.lanzar(alto_en[ciclo], g): return
		if not await espera(1.2, g): return
	await fase_2()


func fase_2() -> void:
	entrar_fase(2)
	var g := j._gen
	Hud.completar_objetivo()
	await j.efectos.rugido(0.9)
	if not valido(g): return
	puntos.crear()
	Hud.mostrar_objetivo("Rompe sus 3 puntos débiles")
	var ayuda := "1) HAB junto a un punto rompe su escudo · 2) ATK mientras brilla (4 s)"
	Hud.mostrar_indicacion(ayuda, ayuda, "habilidad_1")
	Hud.actualizar_jefe(j._vida_total, j._vida_total)
	await j.ataques.bucle(g, 1.0 / 0.7)
