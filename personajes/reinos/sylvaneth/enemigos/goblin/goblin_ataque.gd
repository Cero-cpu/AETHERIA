class_name GoblinAtaque
extends RefCounted
## Tajo de daga del Goblin: se para, prepara y suelta el golpe en FRAME_TAJO.

const FRAME_TAJO := 5   ## frame de la animación "ataque" en que la daga hace daño
const DURACION_GOLPE := 0.12

var g: Goblin
var t_cooldown: float = 0.0


func _init(dueno: Goblin) -> void:
	g = dueno


func iniciar(dir: float) -> void:
	var sprite := g.animated_sprite
	if not sprite or not sprite.sprite_frames.has_animation("ataque"):
		return
	g.estado_actual = Goblin.Estado.ATAQUE
	g.direccion_movimiento = dir
	g.movimiento.actualizar_raycasts()
	sprite.flip_h = dir < 0.0
	if g.hitbox_ataque:
		for c in g.hitbox_ataque.get_children():
			if c is Node2D:
				c.position.x = absf(c.position.x) * dir
	sprite.speed_scale = 1.0
	sprite.play("ataque")


func on_frame_cambiado() -> void:
	if g.estado_actual != Goblin.Estado.ATAQUE or g.animated_sprite.animation != &"ataque":
		return
	if g.animated_sprite.frame == FRAME_TAJO:
		g.velocity.x = g.direccion_movimiento * g.impulso_tajo
		activar_golpe(true)
		g.get_tree().create_timer(DURACION_GOLPE, false).timeout.connect(activar_golpe.bind(false))


func on_animacion_terminada() -> void:
	if g.animated_sprite.animation == &"ataque" and g.estado_actual == Goblin.Estado.ATAQUE:
		terminar()
		g.estado_actual = Goblin.Estado.PERSECUCION if g.objetivo_jugador else Goblin.Estado.PATRULLA


func terminar() -> void:
	activar_golpe(false)
	t_cooldown = g.cooldown_ataque


func activar_golpe(activo: bool) -> void:
	if not is_instance_valid(g):
		return
	if g.hitbox_ataque:
		g.hitbox_ataque.set_deferred("monitoring", activo)
