class_name SelloAstralCadenas
extends RefCounted
## Stun periódico del Sello Astral y cadenas de energía (Line2D) hacia cada atrapado.

var s: SelloAstral
var _cadenas: Dictionary = {} # enemigo -> Line2D


func _init(sello: SelloAstral) -> void:
	s = sello


func aplicar_stun() -> void:
	var dentro: Array = []
	for e in s.get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if (s.global_position + s._centro()).distance_to(e.global_position) <= s.radio:
			dentro.append(e)
			if e.has_method("aplicar_stun"):
				e.aplicar_stun(s.duracion_stun)
	# cadenas: crear/retirar
	for e in _cadenas.keys():
		if not is_instance_valid(e) or e not in dentro:
			if is_instance_valid(_cadenas[e]):
				_cadenas[e].queue_free()
			_cadenas.erase(e)
	for e in dentro:
		if not _cadenas.has(e):
			var l := Line2D.new()
			l.width = 1.0
			l.default_color = SelloAstral.COL_LAVANDA
			l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.add_child(l)
			_cadenas[e] = l


func actualizar(t: float, alfa: float) -> void:
	for e in _cadenas.keys():
		if not is_instance_valid(e):
			continue
		var l: Line2D = _cadenas[e]
		var origen := s._centro()
		var destino: Vector2 = s.to_local(e.global_position) - origen
		var pts := PackedVector2Array()
		var n := 8
		for i in n + 1:
			var f := float(i) / n
			var p := origen + destino * f
			if i > 0 and i < n:
				var perp := destino.orthogonal().normalized()
				p += perp * sin(t * 30.0 + i * 1.7) * 1.5
			pts.append(p)
		l.points = pts
		l.modulate.a = alfa
