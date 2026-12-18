class_name VesperaDefinitivaAtaque
extends RefCounted
## Ráfaga dual procedural por shader y daño en área de la definitiva.

const ShaderAtaqueDual = preload("res://personajes/reinos/lumenar/vespera/ataque_definitiva_vespera.gdshader")

var m: MecanicaDefinitivaVespera


func _init(mecanica: MecanicaDefinitivaVespera) -> void:
	m = mecanica


func desplegar() -> void:
	var p = m.personaje
	if not is_instance_valid(p) or m.ataque_ejecutado:
		return

	m.ataque_ejecutado = true

	# Crear nodo de visualización del shader de ataque procedural
	var contenedor_ataque = Node2D.new()
	contenedor_ataque.global_position = p.global_position

	var rect_efecto = ColorRect.new()
	rect_efecto.size = Vector2(m.radio_impacto_ancho, m.radio_impacto_alto)
	rect_efecto.position = -rect_efecto.size * 0.5
	rect_efecto.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat_ataque = ShaderMaterial.new()
	mat_ataque.shader = ShaderAtaqueDual
	mat_ataque.set_shader_parameter("progreso", 0.0)
	rect_efecto.material = mat_ataque

	contenedor_ataque.add_child(rect_efecto)

	var parent = p.get_parent()
	if parent:
		parent.add_child(contenedor_ataque)
	else:
		p.add_child(contenedor_ataque)

	# Animar el progreso del shader expansivo de ambos brazos
	var tree = p.get_tree()
	if tree:
		var tween_shader = p.create_tween()
		tween_shader.tween_method(func(val: float):
			if is_instance_valid(mat_ataque):
				mat_ataque.set_shader_parameter("progreso", val)
		, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween_shader.finished.connect(contenedor_ataque.queue_free)

	aplicar_dano_area()


func aplicar_dano_area() -> void:
	var p = m.personaje
	if not is_instance_valid(p):
		return

	var pos_centro = p.global_position
	var rango_cuadrado = (m.radio_impacto_ancho * 0.5) * (m.radio_impacto_ancho * 0.5)

	var tree = p.get_tree()
	if not tree:
		return

	for enemigo in tree.get_nodes_in_group("enemigos"):
		if is_instance_valid(enemigo) and enemigo != p:
			var dist_sq = pos_centro.distance_squared_to(enemigo.global_position)
			if dist_sq <= rango_cuadrado:
				if enemigo.has_method("recibir_dano"):
					enemigo.recibir_dano(m.dano_definitiva, pos_centro)
				elif enemigo.has_method("take_damage"):
					enemigo.take_damage(m.dano_definitiva)
