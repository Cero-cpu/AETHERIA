class_name PlazaJefe
extends PlazaModulo
## Pelea contra el Guardián del Velo.
## Contrato con el jefe (guardian_velo.tscn):
##   g.configurar(jugador, puntos_corriente: Array[Vector2], arena_izq_x: float, arena_der_x: float)
##   g.iniciar(); señales fase_cambiada(n), convergencia_lista (-> diálogo c1_e5_convergencia + g.continuar_final()), derrotado.
## El jefe gestiona su barra de HUD, las corrientes y la habilitación de habilidad_definitiva.
## Si el archivo no existe, se usa un stub (espera 2 s).


func pelea() -> void:
	d.cine(true)
	var x := clampf(d.jugador.global_position.x, d.arena_izq.global_position.x + 120.0, d.pos_jefe.global_position.x - 300.0)
	await d.caminar_hasta(x)
	if not vivo():
		return
	d.grieta.visible = true
	d.grieta.modulate.a = 0.0
	d.grieta.scale = Vector2(0.3, 0.3)
	d.create_tween().set_parallel(true).tween_property(d.grieta, "modulate:a", 1.0, 0.6)
	await d.esperar(0.7)
	await d.dialogo(PlazaConfig.D + "c1_e5_grieta.json")
	if not vivo():
		return
	# Entrada de la Guardiana: baja en un pilar de luz y desafía (completa la primera vez, corta en reintentos)
	d.emerge.emerger()
	await _entrada()
	if not vivo():
		return
	await d.dialogo(PlazaConfig.D + "c1_e5_grieta_2.json")
	if not vivo():
		return
	await _combate()
	if not vivo():
		return
	_final()


func _entrada() -> void:
	var g := d._guardian
	if g != null and is_instance_valid(g) and g.has_method("entrada"):
		var vista: bool = EstadoJuego.flags.get("e5_entrada_jefe_vista", false)
		await g.call("entrada", d.util.camara(), vista)
		EstadoJuego.flags["e5_entrada_jefe_vista"] = true


## Golpe: Vespera sale despedida; arena cerrada hasta que cae el jefe.
func _combate() -> void:
	d.cine(false)
	d.jugador.velocity = Vector2(-500, -250)
	EfectosCine.sacudir(d.util.camara(), 6.0, 0.6)
	d.arena.activar(true)
	await d.esperar(0.9)
	if not vivo():
		return
	if d._guardian != null and is_instance_valid(d._guardian):
		if d._guardian.has_signal("convergencia_lista"):
			d._guardian.connect("convergencia_lista", on_convergencia)
		d._guardian.call("iniciar")
		await d._guardian.derrotado
	else:
		await d.esperar(2.0)   # stub: el jefe aún no existe


func on_convergencia() -> void:
	await d.dialogo(PlazaConfig.D + "c1_e5_convergencia.json")
	if d._guardian != null and is_instance_valid(d._guardian):
		d._guardian.call("continuar_final")


func _final() -> void:
	d.arena.activar(false)
	if is_instance_valid(d.plataformas):
		d.plataformas.limpiar()
	Audio.musica("victoria", 0.4)
	d.get_tree().create_timer(12.0).timeout.connect(func():
		if Audio.musica_actual() == "victoria":
			Audio.musica("plaza", 3.0))
	Hud.ocultar_jefe()
	d.grieta.visible = false
	# la lluvia de runas ya cayó: liberar el nodo del jefe tras unos segundos
	var jefe_ref := d._guardian
	d._guardian = null
	if jefe_ref != null and is_instance_valid(jefe_ref):
		d.get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(jefe_ref):
				jefe_ref.queue_free())
