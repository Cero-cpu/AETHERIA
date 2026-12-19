class_name PlazaEmerge
extends PlazaModulo
## Aparición de la Guardiana: grieta, instancia del jefe, plataformas de luz y entrada (o aparición simple).


func emerger() -> void:
	Audio.sfx("jefe_rugido")
	d.estados.apagar_energia(true)
	EfectosCine.sacudir(d.util.camara(), 4.0, 1.5)
	d.create_tween().tween_property(d.grieta, "scale", Vector2(1.6, 1.6), 1.2)
	if not ResourceLoader.exists(PlazaConfig.RUTA_JEFE):
		return
	var g := (load(PlazaConfig.RUTA_JEFE) as PackedScene).instantiate()
	d._guardian = g
	d.pos_jefe.add_child(g)
	var pts: Array[Vector2] = []
	for m in d.puntos_corriente.get_children():
		pts.append((m as Node2D).global_position)
	if g.has_method("configurar"):
		g.call("configurar", d.jugador, pts, d.arena_izq.global_position.x, d.arena_der.global_position.x)
	_plataformas(g)
	if g.has_method("entrada"):
		return   # su propia entrada cinemática se encarga de aparecer
	_aparicion_simple(g)


## Plataformas de luz: nacen con la fase 1 y se acumulan con cada fase.
func _plataformas(g: Node) -> void:
	if is_instance_valid(d.plataformas):
		d.plataformas.queue_free()
	d.plataformas = PlataformasLuz.new()
	d.add_child(d.plataformas)
	d.plataformas.activar_fase(1)
	if g.has_signal("fase_cambiada"):
		g.connect("fase_cambiada", d.plataformas.activar_fase)


## Jefe sin entrada propia: fundido de entrada y crecimiento.
func _aparicion_simple(g: Node) -> void:
	if g is CanvasItem:
		var ci := g as CanvasItem
		ci.modulate.a = 0.0
		d.create_tween().tween_property(ci, "modulate:a", 1.0, 1.5)
	if g is Node2D:
		var n2 := g as Node2D
		var s0 := n2.scale
		n2.scale = s0 * 0.3
		d.create_tween().tween_property(n2, "scale", s0, 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
