class_name PlazaGuion
extends PlazaModulo
## Guion de la plaza: Despojados -> jefe -> epílogo, con reanudación según lo ya hecho.


func secuencia() -> void:
	if d.hecho("epilogo"):   # capítulo ya terminado: plaza en calma al instante
		d.estados.libre()
		return
	await d.esperar(0.8)
	if not vivo():
		return
	if d.hecho("jefe"):   # p. ej. app cerrada durante el epílogo
		d.estados.tras_jefe()
		await d.epilogo.correr()
		return
	if not (d.hecho("despojados") or EstadoJuego.flags.get("e5_despojados_hechos", false)):
		await d.despojados.fase()
		if not vivo():
			return
		d.marcar("despojados")
		EstadoJuego.flags["e5_despojados_hechos"] = true
		EstadoJuego.guardar_instantanea()
		Partida.autoguardar("e5_despojados")
	else:
		# Reintento tras morir en el jefe: sin barrera ni civiles, directo a la intro del jefe.
		d.estados.tras_jefe(false)
	await d.jefe.pelea()
	if not vivo():
		return
	d.marcar("jefe")
	EstadoJuego.flags["c1_jefe_derrotado"] = true
	EstadoJuego.guardar_instantanea()
	Partida.autoguardar("e5_jefe")
	await d.epilogo.correr()
