class_name GoblinDano
extends RefCounted
## Daño, hitstun, stun por habilidades y muerte del Goblin.

var g: Goblin
var _estado_pre_stun: Goblin.Estado = Goblin.Estado.PATRULLA


func _init(dueno: Goblin) -> void:
	g = dueno


func recibir(cantidad: float, origen: Vector2) -> void:
	if g.estado_actual == Goblin.Estado.MUERTO:
		return
	if g.estado_actual == Goblin.Estado.ATAQUE:
		g.ataque.terminar()
	g.vida_actual = maxf(g.vida_actual - cantidad, 0.0)
	g.vida_cambiada.emit(g.vida_actual, g.vida_maxima)
	# Salto de impacto y retroceso
	g.velocity.y = g.fuerza_salto_impacto
	if origen != Vector2.ZERO:
		var dir_x := signf(g.global_position.x - origen.x)
		if dir_x == 0.0:
			dir_x = -g.direccion_movimiento
		g.velocity.x = dir_x * g.fuerza_retroceso
	else:
		g.velocity.x = -g.direccion_movimiento * g.fuerza_retroceso
	g.efectos.blanquear()
	if g.vida_actual > 0.0:
		Juice.golpe_dado(g)
	g.efectos.deformar_golpe()
	if g.vida_actual <= 0.0:
		morir()
	else:
		g.estado_actual = Goblin.Estado.HERIDO
		if g.get_tree():
			g.get_tree().create_timer(g.duracion_hitstun, false).timeout.connect(_fin_hitstun)


func _fin_hitstun() -> void:
	if not is_instance_valid(g):
		return
	if g.estado_actual == Goblin.Estado.HERIDO:
		g.estado_actual = Goblin.Estado.PERSECUCION if g.objetivo_jugador else Goblin.Estado.PATRULLA


func aplicar_stun(duracion: float) -> void:
	if g.estado_actual == Goblin.Estado.MUERTO or g.estado_actual == Goblin.Estado.STUNNED:
		return
	if g.estado_actual == Goblin.Estado.ATAQUE:
		g.ataque.terminar()
		_estado_pre_stun = Goblin.Estado.PERSECUCION
	else:
		_estado_pre_stun = g.estado_actual
	g.estado_actual = Goblin.Estado.STUNNED
	g.esta_stunned = true
	g.velocity = Vector2.ZERO
	# Congelar la animación y teñir de violeta-azulado
	if g.animated_sprite:
		g.animated_sprite.pause()
		g.animated_sprite.modulate = Color(0.65, 0.55, 1.0, 1.0)
	if g.get_tree():
		g.get_tree().create_timer(duracion, false).timeout.connect(_liberar_stun)


func _liberar_stun() -> void:
	if not is_instance_valid(g):
		return
	if g.estado_actual != Goblin.Estado.STUNNED:
		return
	g.esta_stunned = false
	if g.animated_sprite:
		g.animated_sprite.play()
		g.animated_sprite.modulate = Color.WHITE
	if _estado_pre_stun == Goblin.Estado.HERIDO:
		g.estado_actual = Goblin.Estado.PERSECUCION if g.objetivo_jugador else Goblin.Estado.PATRULLA
	else:
		g.estado_actual = _estado_pre_stun


func morir() -> void:
	g.ataque.activar_golpe(false)
	g.estado_actual = Goblin.Estado.MUERTO
	Juice.muerte_enemigo(g)
	g.enemigo_muerto.emit()
	g.velocity = Vector2.ZERO
	if g.animated_sprite:
		g.animated_sprite.modulate = Color.WHITE
	g.set_collision_layer_value(1, false)
	g.set_collision_mask_value(1, false)
	# Desvanecimiento y destrucción
	if g.animated_sprite:
		var tween := g.create_tween().set_parallel(true)
		tween.tween_property(g.animated_sprite, "modulate:a", 0.0, 0.4)
		tween.tween_property(g.animated_sprite, "scale", g.animated_sprite.scale * 0.7, 0.4)
		tween.finished.connect(g.queue_free)
	else:
		g.queue_free()
