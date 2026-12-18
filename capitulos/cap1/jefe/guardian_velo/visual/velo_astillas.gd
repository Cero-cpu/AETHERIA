class_name VeloAstillas
extends VeloModulo
## Astillas de cristal que orbitan al Guardián (diseño viejo del cuerpo).

var shards: Array = []


func crear() -> void:
	var cols := [VeloConst.PLATA, VeloConst.VIOLETA, VeloConst.LAVANDA, Color("#4A36A0"), VeloConst.PLATA]
	for i in 12:
		var p := Polygon2D.new()
		var n := randi_range(3, 5)
		var pts := PackedVector2Array()
		var r := randf_range(4.0, 9.0)
		for k in n:
			var a := TAU * k / n + randf_range(-0.3, 0.3)
			pts.append(Vector2.from_angle(a) * r * randf_range(0.6, 1.2) * Vector2(0.7, 1.4).rotated(0.0).length() * 0.8)
		p.polygon = pts
		var c: Color = cols[i % cols.size()]
		p.color = Color(c.r, c.g, c.b, randf_range(0.55, 0.9))
		p.antialiased = false
		p.z_index = 1 if i % 3 != 0 else -1
		j._astillas.add_child(p)
		shards.append({
			"n": p, "a": randf() * TAU, "rx": randf_range(70.0, 125.0), "ry": randf_range(45.0, 95.0),
			"v": randf_range(0.5, 1.2) * (1.0 if i % 2 == 0 else -1.0), "rot": randf_range(-3.0, 3.0), "ph": randf() * TAU,
		})


func mover(delta: float) -> void:
	var tension := 1.0 + j._energia * 0.8
	for s in shards:
		s["a"] += delta * s["v"] * tension
		var n: Polygon2D = s["n"]
		var k := 1.0 - 0.25 * j._barrera
		n.position = Vector2(cos(s["a"]) * s["rx"] * k, VeloConst.CENTRO_Y + sin(s["a"]) * s["ry"] * k + sin(j.proceso.t * 2.0 + s["ph"]) * 4.0)
		n.rotation += delta * s["rot"]
