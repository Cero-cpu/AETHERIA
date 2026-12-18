class_name VeloEntrada
extends VeloModulo
## Entrada cinemática: baja del cielo en un pilar de luz con el aura encendiéndose, aterriza y lanza el
## gesto de desafío. `cam_jugador` vuelve a ser la cámara activa al terminar. `corta` (reintentos):
## aparece ya en el suelo y solo hace un desafío breve.

var apoyo: VeloEntradaApoyo


func _init(dueno: GuardianVelo) -> void:
	super(dueno)
	apoyo = VeloEntradaApoyo.new(dueno)


func entrada(cam_jugador: Camera2D, corta := false) -> void:
	var cam := apoyo.camara_cine(cam_jugador)
	j._aura_k = 0.0
	if j._sprite:
		j._sprite.modulate.a = 0.0
	var pilar := apoyo.pilar_luz()
	if corta:
		await _corta(cam, pilar)
	else:
		await _larga(cam, pilar)
	if not vivo():
		return
	pilar.queue_free()
	await _devolver(cam, cam_jugador)   # la cámara vuelve con Vespera
	if vivo():
		j._aura_k = 1.0


func _corta(cam: Camera2D, pilar: Polygon2D) -> void:
	var tw0 := j.create_tween().set_parallel(true)
	tw0.tween_property(pilar, "modulate:a", 1.0, 0.25)
	tw0.tween_property(j._sprite, "modulate:a", 1.0, 0.35)
	tw0.tween_property(j, "_aura_k", 1.0, 0.5)
	if cam:
		tw0.tween_property(cam, "global_position", j.global_position + Vector2(0, VeloConst.CENTRO_Y), 0.5).set_trans(Tween.TRANS_SINE)
	await j.get_tree().create_timer(0.35, false).timeout
	if not vivo():
		return
	j.create_tween().tween_property(pilar, "modulate:a", 0.0, 0.4)
	await apoyo.gesto_desafio(0.45, 0.5)


func _larga(cam: Camera2D, pilar: Polygon2D) -> void:
	# 1) la cámara deja a Vespera y busca la grieta; el pilar de luz cae del cielo
	if cam:
		var tc := j.create_tween().set_parallel(true)
		var foco := j.global_position + Vector2(0, VeloConst.CENTRO_Y - 10.0)
		tc.tween_property(cam, "global_position", foco, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tc.tween_property(cam, "zoom", cam.zoom * 1.25, 3.2).set_trans(Tween.TRANS_SINE)
	j.create_tween().tween_property(pilar, "modulate:a", 1.0, 0.7)
	Audio.sfx("hechizo_impacto", -8.0)
	j.efectos.energia_pulso(0.6)
	await j.get_tree().create_timer(0.8, false).timeout
	if not vivo():
		return
	# 2) desciende dentro del pilar mientras el aura se enciende
	j._cuerpo.position.y = -190.0
	var td := j.create_tween().set_parallel(true)
	td.tween_property(j._cuerpo, "position:y", 0.0, 1.8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	td.tween_property(j._sprite, "modulate:a", 1.0, 0.9)
	td.tween_property(j, "_aura_k", 1.0, 1.6)
	await j.get_tree().create_timer(1.5, false).timeout
	if not vivo():
		return
	# 3) aterriza: polvo de luz, temblor y su nombre
	Audio.sfx("jefe_impacto", -4.0)
	j.efectos.sacudir(5.0, 0.4)
	j.efectos.flash(0.5)
	j.efectos.chispas_inmune(j.global_position + Vector2(-14, -4))
	j.efectos.chispas_inmune(j.global_position + Vector2(14, -4))
	j.create_tween().tween_property(pilar, "modulate:a", 0.0, 0.8)
	TituloCine.zona(j.nombre_jefe)
	await j.get_tree().create_timer(0.7, false).timeout
	if vivo():
		await apoyo.gesto_desafio(0.9, 1.1)   # 4) gesto de desafío


func _devolver(cam: Camera2D, cam_jugador: Camera2D) -> void:
	if not cam:
		return
	var destino := cam_jugador.get_screen_center_position() if cam_jugador else cam.global_position
	var tv := j.create_tween().set_parallel(true)
	tv.tween_property(cam, "global_position", destino, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tv.tween_property(cam, "zoom", cam_jugador.zoom if cam_jugador else cam.zoom, 0.6)
	await tv.finished
	if cam_jugador and is_instance_valid(cam_jugador):
		cam_jugador.make_current()
	cam.queue_free()
