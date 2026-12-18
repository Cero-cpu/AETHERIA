class_name VeloPuntos
extends VeloModulo
## Puntos vulnerables de la fase 2: creación, barra de vida del jefe y paso a la fase 3 al romperse todos.


func crear() -> void:
	for i in VeloConst.OFFSETS_PUNTOS.size():
		var p: PuntoVulnerable = VeloConst.ESC_PUNTO.instantiate()
		p.vida_max = j.vida_por_punto
		p.radio = 10.0   # corazones medianos junto a su cuerpo (la colisión sigue igual)
		p.set_meta("offset", VeloConst.OFFSETS_PUNTOS[i])
		j._puntos.add_child(p)
		p.position = Vector2(0, VeloConst.CENTRO_Y)
		p.destruido.connect(_on_punto_destruido)
		p.vida_cambiada.connect(func(_v, _m): _actualizar_barra())
		j._vivos.append(p)


func _actualizar_barra() -> void:
	var suma := 0.0
	for p in j._vivos:
		if is_instance_valid(p):
			suma += p.vida
	Hud.actualizar_jefe(suma, j._vida_total)


func _on_punto_destruido(_p: PuntoVulnerable) -> void:
	Audio.sfx("hechizo_impacto")
	_actualizar_barra()
	j.anim.animar("herida")
	j.efectos.flash(0.6)
	j.efectos.sacudir(5.0, 0.3)
	var vivos := 0
	for p in j._vivos:
		if is_instance_valid(p) and not p.muerto:
			vivos += 1
	if vivos == 0 and j.fase == 2:
		j.fases.fase3.iniciar()
