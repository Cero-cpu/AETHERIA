class_name VeloEntradaApoyo
extends VeloModulo
## Apoyo de la entrada cinemática: gesto de desafío, cámara propia y pilar de luz.


## Alza la guadaña (alzar), ruge con el aura estallando y vuelve al reposo.
func gesto_desafio(subida: float, sostener: float) -> void:
	j.anim.cargar(subida, "alzar")
	await j.get_tree().create_timer(subida, false).timeout
	if not vivo():
		return
	Audio.sfx("jefe_rugido")
	j.efectos.flash(0.9)
	j.efectos.sacudir(6.0, sostener)
	j.efectos.energia_pulso(1.2)
	var s0 := j._aura.scale
	var ta := j.create_tween()
	ta.tween_property(j._aura, "scale", s0 * 1.7, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ta.tween_property(j._aura, "scale", s0, sostener).set_trans(Tween.TRANS_SINE)
	await j.get_tree().create_timer(sostener, false).timeout
	if not vivo():
		return
	j.anim.soltar(0.5)
	await j.get_tree().create_timer(0.5, false).timeout


## Cámara propia para la cinemática: arranca donde mira la del jugador y con sus límites.
func camara_cine(cam_jugador: Camera2D) -> Camera2D:
	if cam_jugador == null or not is_instance_valid(cam_jugador):
		return null
	var cam := Camera2D.new()
	cam.name = "CamaraEntrada"
	j.get_parent().add_child(cam)
	cam.global_position = cam_jugador.get_screen_center_position()
	cam.zoom = cam_jugador.zoom
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		cam.set_limit(lado, cam_jugador.get_limit(lado))
	cam.make_current()
	return cam


## Columna de luz lavanda que cae del cielo sobre ella (aditiva, se desvanece hacia arriba).
func pilar_luz() -> Polygon2D:
	var p := Polygon2D.new()
	var ancho := 34.0
	var alto := 420.0
	p.polygon = PackedVector2Array([Vector2(-ancho, -alto), Vector2(ancho, -alto), Vector2(ancho * 0.7, 0), Vector2(-ancho * 0.7, 0)])
	var arriba := Color(VeloConst.LAVANDA, 0.0)
	var abajo := Color(VeloConst.LAVANDA, 0.55)
	p.vertex_colors = PackedColorArray([arriba, arriba, abajo, abajo])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.modulate.a = 0.0
	p.z_index = -1
	j.add_child(p)
	return p
