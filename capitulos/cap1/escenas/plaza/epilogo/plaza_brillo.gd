class_name PlazaBrillo
extends PlazaModulo
## Brillo de la marca en la muñeca de Vespera (evento e5_marca_muneca).


func mostrar() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	tex.gradient = g
	var s := Sprite2D.new()
	s.texture = tex
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.modulate = Color(0.7, 0.72, 0.78, 0.0)
	s.scale = Vector2(0.12, 0.12)
	s.position = Vector2(8, -14)
	s.z_index = 10
	d.jugador.add_child(s)
	var t := d.create_tween()
	t.tween_property(s, "modulate:a", 0.9, 0.35)
	t.tween_property(s, "modulate:a", 0.2, 0.35)
	t.tween_property(s, "modulate:a", 0.8, 0.3)
	t.tween_property(s, "modulate:a", 0.0, 0.6)
	t.tween_callback(s.queue_free)
