class_name PlazaArena
extends PlazaModulo
## Muros invisibles y límites de cámara de la arena del jefe.


func activar(activa: bool) -> void:
	var cam := d.util.camara()
	if activa:
		for x in [d.arena_izq.global_position.x - 8.0, d.arena_der.global_position.x + 8.0]:
			var b := PlazaMuro.crear(x)
			d.add_child(b)
			d.muros.append(b)
		if cam:
			cam.limit_left = int(d.arena_izq.global_position.x)
			cam.limit_right = int(d.arena_der.global_position.x)
	else:
		for b in d.muros:
			b.queue_free()
		d.muros.clear()
		if cam and cam.has_method("setup_fixed_limits"):
			cam.call("setup_fixed_limits")
			d._fijar_limites(cam)
