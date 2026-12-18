class_name PersonajeLevitacion
extends RefCounted
## Levitación cinemática (final del jefe): flota quieto a una altura con pose fija, sin gravedad ni input.

var p: PersonajeBase
var _y := 0.0
var _t := 0.0
var _bloqueo_previo := false


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func iniciar(y_objetivo: float, anim: String, frame_pose: int) -> void:
	_y = y_objetivo
	_t = 0.0
	_bloqueo_previo = p.entrada_bloqueada
	p.entrada_bloqueada = true
	p.levitando = true
	p.velocity = Vector2.ZERO
	var spr := p.animated_sprite
	if spr and spr.sprite_frames and spr.sprite_frames.has_animation(anim):
		spr.animation = anim
		spr.frame = mini(frame_pose, spr.sprite_frames.get_frame_count(anim) - 1)
		spr.pause()


func terminar() -> void:
	if not p.levitando:
		return
	p.levitando = false
	p.entrada_bloqueada = _bloqueo_previo
	if p.animated_sprite:
		p.animated_sprite.play()


func procesar(delta: float) -> void:
	_t += delta
	p.velocity = Vector2.ZERO
	var y_meta := _y + roundf(sin(_t * 2.2) * 2.0)   # sube/baja de a píxel entero
	p.global_position.y = move_toward(p.global_position.y, y_meta, 60.0 * delta)
