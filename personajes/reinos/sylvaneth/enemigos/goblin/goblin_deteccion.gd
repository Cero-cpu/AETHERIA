class_name GoblinDeteccion
extends RefCounted
## Conexión de áreas del Goblin: detección del jugador, daño por contacto y golpes recibidos.

var g: Goblin


func _init(dueno: Goblin) -> void:
	g = dueno


func conectar() -> void:
	if g.area_deteccion:
		g.area_deteccion.body_entered.connect(_on_deteccion_entra)
		g.area_deteccion.body_exited.connect(_on_deteccion_sale)
	if g.hitbox:
		g.hitbox.body_entered.connect(_on_hitbox_body_entered)
		g.hitbox.area_entered.connect(_on_hitbox_area_entered)
	if g.hurtbox:
		g.hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	if g.hitbox_ataque:
		g.hitbox_ataque.body_entered.connect(_on_hitbox_body_entered.bind(g.dano_ataque))
		g.hitbox_ataque.area_entered.connect(_on_hitbox_area_entered.bind(g.dano_ataque))
	if g.animated_sprite:
		g.animated_sprite.frame_changed.connect(g.ataque.on_frame_cambiado)
		g.animated_sprite.animation_finished.connect(g.ataque.on_animacion_terminada)


func _on_deteccion_entra(body: Node2D) -> void:
	if body.is_in_group("jugador") or body.get("is_attacking") != null or "facing_direction" in body:
		g.objetivo_jugador = body
		if g.estado_actual == Goblin.Estado.PATRULLA:
			g.estado_actual = Goblin.Estado.PERSECUCION


func _on_deteccion_sale(body: Node2D) -> void:
	if body == g.objetivo_jugador:
		g.objetivo_jugador = null
		if g.estado_actual == Goblin.Estado.PERSECUCION:
			g.estado_actual = Goblin.Estado.PATRULLA


func _on_hitbox_body_entered(body: Node2D, dano: float = -1.0) -> void:
	if body == g:
		return
	var d := dano if dano >= 0.0 else g.dano_contacto
	if body.has_method("recibir_dano"):
		body.recibir_dano(d, g.global_position)
	elif body.has_method("take_damage"):
		body.take_damage(d)


func _on_hitbox_area_entered(area: Area2D, dano: float = -1.0) -> void:
	var dueno := area.owner
	if dueno and dueno != g and dueno.has_method("recibir_dano"):
		dueno.recibir_dano(dano if dano >= 0.0 else g.dano_contacto, g.global_position)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area and "direccion" in area and not (area.owner is Goblin):
		var dano: float = area.get("dano") if "dano" in area else 15.0
		g.recibir_dano(dano, area.global_position)
