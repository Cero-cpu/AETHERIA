class_name ImpDeteccion
extends RefCounted
## Conexión de áreas del Imp: detección del jugador, rango de ataque, contacto y golpes recibidos.

var i: ImpMagico


func _init(dueno: ImpMagico) -> void:
	i = dueno


func conectar() -> void:
	if i.area_deteccion:
		i.area_deteccion.body_entered.connect(_on_deteccion_entra)
		i.area_deteccion.body_exited.connect(_on_deteccion_sale)
	if i.area_rango_ataque:
		i.area_rango_ataque.body_entered.connect(_on_rango_ataque_entra)
	if i.hitbox:
		i.hitbox.body_entered.connect(_on_hitbox_body_entered)
		i.hitbox.area_entered.connect(_on_hitbox_area_entered)
	if i.hurtbox:
		i.hurtbox.area_entered.connect(_on_hurtbox_area_entered)


func _on_deteccion_entra(body: Node2D) -> void:
	if body == i:
		return
	if body.is_in_group("jugador") or body.get("is_attacking") != null or "facing_direction" in body:
		i.objetivo_jugador = body
		if i.estado_actual == ImpMagico.Estado.IDLE or i.estado_actual == ImpMagico.Estado.PATRULLA:
			i.estado_actual = ImpMagico.Estado.PERSECUCION


func _on_deteccion_sale(body: Node2D) -> void:
	if body == i.objetivo_jugador:
		i.objetivo_jugador = null
		if i.estado_actual == ImpMagico.Estado.PERSECUCION:
			i.estado_actual = ImpMagico.Estado.IDLE


func _on_rango_ataque_entra(body: Node2D) -> void:
	if body.is_in_group("jugador") or body == i.objetivo_jugador:
		if i.timer_cooldown <= 0.0 and i.estado_actual == ImpMagico.Estado.PERSECUCION:
			i.ataque.iniciar()


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body == i or body.is_in_group("enemigos"):
		return
	if body.has_method("recibir_dano"):
		body.recibir_dano(i.dano_contacto, i.global_position)
	elif body.has_method("take_damage"):
		body.take_damage(i.dano_contacto)


func _on_hitbox_area_entered(area: Area2D) -> void:
	var dueno := area.owner if area.owner else area
	if dueno and dueno != i and not dueno.is_in_group("enemigos") and dueno.has_method("recibir_dano"):
		dueno.recibir_dano(i.dano_contacto, i.global_position)


## Daño por proyectiles del jugador.
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area and not (area.owner is ImpMagico) and not area.is_in_group("enemigos"):
		if "direccion" in area or "dano" in area:
			var dano: float = area.get("dano") if "dano" in area else 15.0
			i.recibir_dano(dano, area.global_position)
