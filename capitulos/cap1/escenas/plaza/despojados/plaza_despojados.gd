class_name PlazaDespojados
extends PlazaModulo
## Escena 5: se rompe la barrera y hay que derrotar a la oleada de Despojados.


func fase() -> void:
	d.cine(true)
	await _romper_barrera()
	if not vivo():
		return
	d.oleada.iniciar()
	var enemigos := d.oleada.enemigos.duplicate()
	_congelar(enemigos, Node.PROCESS_MODE_DISABLED)   # quietos durante el diálogo
	await d.dialogo(PlazaConfig.D + "c1_e5_despojados.json")
	if not vivo():
		return
	_congelar(enemigos, Node.PROCESS_MODE_INHERIT)
	d.cine(false)
	d.objetivo("Derrota a los Despojados y protege a los habitantes de Lumenar")
	await d.oleada.oleada_completada
	if not vivo():
		return
	d.objetivo_ok()


func _congelar(enemigos: Array, modo: Node.ProcessMode) -> void:
	for e in enemigos:
		if is_instance_valid(e):
			e.process_mode = modo


func _romper_barrera() -> void:
	var cam := d.util.camara()
	Hud.destello(Color(0.85, 0.78, 1.0), 0.6)
	EfectosCine.sacudir(cam, 5.0, 1.0)
	d.chispas.restart()
	d.chispas.emitting = true
	var mat := d.barrera.material as ShaderMaterial
	var tw := d.create_tween()
	tw.tween_method(func(v): mat.set_shader_parameter("progreso", v), 0.0, 1.0, 1.4)
	await tw.finished
	d.barrera.visible = false
	await d.esperar(0.4)
