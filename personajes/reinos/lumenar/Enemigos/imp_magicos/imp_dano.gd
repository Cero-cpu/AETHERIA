class_name ImpDano
extends RefCounted
## Daño, hitstun y stun del Imp. La muerte vive en ImpMuerte.

var i: ImpMagico
var _estado_pre_stun: ImpMagico.Estado = ImpMagico.Estado.IDLE


func _init(dueno: ImpMagico) -> void:
	i = dueno


func recibir(cantidad: float, origen: Vector2) -> void:
	if i.estado_actual == ImpMagico.Estado.MUERTO:
		return
	i.vida_actual = maxf(i.vida_actual - cantidad, 0.0)
	i.vida_cambiada.emit(i.vida_actual, i.vida_maxima)
	# Retroceso aéreo opuesto al impacto, con impulso ascendente
	if origen != Vector2.ZERO:
		var dir_impacto := (i.global_position - origen).normalized()
		if dir_impacto.y > -0.2:
			dir_impacto.y = -0.35
		i.velocity = dir_impacto.normalized() * i.fuerza_retroceso
	else:
		i.velocity = Vector2(-i.direccion_mirada * 0.8, -0.6).normalized() * i.fuerza_retroceso
	i.efectos.blanquear()
	if i.vida_actual > 0.0:
		Juice.golpe_dado(i)
	i.efectos.deformar_golpe()
	if i.vida_actual <= 0.0:
		i.muerte.morir()
		return
	i.esta_atacando = false
	i.estado_actual = ImpMagico.Estado.HERIDO
	i.animacion.reproducir("hit")
	if i.get_tree():
		i.get_tree().create_timer(i.duracion_hitstun, false).timeout.connect(_fin_hitstun)


func _fin_hitstun() -> void:
	if not is_instance_valid(i):
		return
	if i.estado_actual == ImpMagico.Estado.HERIDO:
		i.estado_actual = ImpMagico.Estado.PERSECUCION if i.objetivo_jugador else ImpMagico.Estado.IDLE


func aplicar_stun(duracion: float) -> void:
	if i.estado_actual == ImpMagico.Estado.MUERTO or i.estado_actual == ImpMagico.Estado.STUNNED:
		return
	_estado_pre_stun = i.estado_actual
	i.estado_actual = ImpMagico.Estado.STUNNED
	i.velocity = Vector2.ZERO
	if i.animated_sprite:
		i.animated_sprite.pause()
		i.animated_sprite.modulate = Color(0.65, 0.55, 1.0, 1.0)
	if i.get_tree():
		i.get_tree().create_timer(duracion, false).timeout.connect(_liberar_stun)


func _liberar_stun() -> void:
	if not is_instance_valid(i):
		return
	if i.estado_actual != ImpMagico.Estado.STUNNED:
		return
	if i.animated_sprite:
		i.animated_sprite.play()
		i.animated_sprite.modulate = Color.WHITE
	i.estado_actual = ImpMagico.Estado.PERSECUCION if i.objetivo_jugador else ImpMagico.Estado.IDLE
