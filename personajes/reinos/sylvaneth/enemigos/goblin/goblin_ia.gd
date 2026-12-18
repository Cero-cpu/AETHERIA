class_name GoblinIA
extends RefCounted
## Bucle físico del Goblin: stun, gravedad y despacho según el estado actual.

var g: Goblin


func _init(dueno: Goblin) -> void:
	g = dueno


func procesar(delta: float) -> void:
	if g.estado_actual == Goblin.Estado.MUERTO:
		return
	if g.estado_actual == Goblin.Estado.STUNNED:
		_procesar_stun(delta)
		return
	# Más pesado al caer: sensación de peso tipo Hollow Knight
	if not g.is_on_floor():
		var mult := 1.25 if g.velocity.y > 0.0 else 1.0
		g.velocity.y += g.gravedad * mult * delta
	if g.huyendo:
		g.huida.procesar(delta)
		g.move_and_slide()
		g.animacion.actualizar()
		return
	if g.ataque.t_cooldown > 0.0:
		g.ataque.t_cooldown -= delta
	match g.estado_actual:
		Goblin.Estado.PATRULLA:
			g.movimiento.patrulla(delta)
		Goblin.Estado.PERSECUCION:
			g.movimiento.persecucion(delta)
		Goblin.Estado.HERIDO:
			g.movimiento.herido(delta)
		Goblin.Estado.ATAQUE:
			g.velocity.x = move_toward(g.velocity.x, 0.0, g.friccion * delta)
	g.move_and_slide()
	g.animacion.actualizar()


## Parálisis temporal: congela toda acción salvo la caída.
func _procesar_stun(delta: float) -> void:
	g.velocity.x = move_toward(g.velocity.x, 0.0, g.friccion * 3.0 * delta)
	if not g.is_on_floor():
		g.velocity.y += g.gravedad * delta
	g.move_and_slide()
