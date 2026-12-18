class_name VeloCierre
extends VeloModulo
## Secuencia final: sellos astrales, desintegración del Guardián y señal `derrotado`.


func secuencia_final() -> void:
	j.activo = false
	j._desintegrando = true
	for p in j._vivos:
		if is_instance_valid(p):
			p.queue_free()
	_sellos()
	j._energia = 2.0
	j.efectos.sacudir(4.0, 1.2)
	j.create_tween().tween_property(j, "_barrera", 1.0, 0.8)
	await j.get_tree().create_timer(1.3, false).timeout
	if not vivo():
		return
	_desintegrar()
	await j.get_tree().create_timer(2.2, false).timeout
	if not vivo():
		return
	j._cuerpo.visible = false
	j._overlay.visible = false
	Audio.sfx("jefe_derrotado")
	if j.jugador and is_instance_valid(j.jugador):
		j.jugador.terminar_levitacion()
	j.derrotado.emit()


## Sello gigante bajo los pies del Guardián y uno menor bajo Vespera.
func _sellos() -> void:
	var grande := SelloAstral.invocar_en(Vector2(j.global_position.x, j._suelo_y), false, 3.4)
	if grande:
		grande.radio = 120.0
		grande.elevacion = 120.0   # círculo vertical apoyado en el suelo, detrás del Guardián
		grande.z_index = -1
	if j.jugador and is_instance_valid(j.jugador):
		var chico := SelloAstral.invocar_en(j.jugador.global_position, false, 3.4)
		if chico:
			chico.radio = 55.0
			chico.elevacion = 0.0   # círculo vertical centrado en Vespera, como un halo tras ella


func _desintegrar() -> void:
	Hud.destello(Color("#E8EEFF"), 0.9)
	j.efectos.sacudir(9.0, 0.7)
	j._lluvia.emitting = true
	j._runas1.emitting = false
	j._runas2.emitting = false
	var dis := j.create_tween().set_parallel(true)
	dis.tween_property(j._overlay, "modulate:a", 0.0, 0.8)
	for m in j._mats:
		dis.tween_property(m, "shader_parameter/desintegrar", 1.0, 1.7).set_ease(Tween.EASE_IN)
	if j._sprite:
		j.anim.animar("derrota")   # cae de rodillas y se desvanece ya arrodillada
		dis.tween_property(j._sprite, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN).set_delay(0.7)
	dis.tween_property(j._aura, "modulate:a", 0.0, 1.4)
	for s in j.proceso.astillas.shards:
		var n: Polygon2D = s["n"]
		dis.tween_property(n, "modulate:a", 0.0, 1.2)
		s["v"] *= 4.0
		s["rx"] *= 1.8
