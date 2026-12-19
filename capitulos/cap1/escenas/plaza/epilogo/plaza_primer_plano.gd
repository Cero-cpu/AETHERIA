class_name PlazaPrimerPlano
extends PlazaModulo
## Primer plano del puño de Kaelen sobre fondo oscuro con viñeta (overlay del epílogo).


func mostrar() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	d.add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.01, 0.06, 1.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(fondo)
	var vp := d.get_viewport().get_visible_rect().size
	var k := (load(PlazaConfig.RUTA_KAELEN) as PackedScene).instantiate() as Node2D
	k.scale = Vector2.ONE * (minf(vp.x, vp.y) / 24.0)
	capa.add_child(k)
	k.position = vp * 0.5 - (k.get_node("Puno") as Node2D).position * k.scale.x
	var luz := k.get_node_or_null("Puno/Luz")
	if luz:
		luz.visible = false   # la PointLight2D no hace falta en el overlay
	var vig := _vineta()
	capa.add_child(vig)
	fondo.modulate.a = 0.0
	k.modulate.a = 0.0
	vig.modulate.a = 0.0
	var t := d.create_tween().set_parallel(true)
	t.tween_property(fondo, "modulate:a", 1.0, 0.5)
	t.tween_property(k, "modulate:a", 1.0, 0.5)
	t.tween_property(vig, "modulate:a", 1.0, 0.5)
	await t.finished
	await d.esperar(2.6)


func _vineta() -> TextureRect:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 1)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	tex.gradient = g
	var vig := TextureRect.new()
	vig.texture = tex
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return vig
