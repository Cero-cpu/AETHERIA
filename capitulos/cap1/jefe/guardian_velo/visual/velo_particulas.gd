class_name VeloParticulas
extends VeloModulo
## Runas flotantes y lluvia de runas del Guardián.


func preparar() -> void:
	var runas := [
		load("res://assets/cap1/efectos/runas/runa_1_blanca.png"),
		load("res://assets/cap1/efectos/runas/runa_4_blanca.png"),
	]
	var emisores := [j._runas1, j._runas2]
	for i in 2:
		var e: GPUParticles2D = emisores[i]
		e.texture = runas[i]
		e.amount = 22
		e.lifetime = 3.4
		e.position = Vector2(0, VeloConst.CENTRO_Y)
		e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		e.process_material = _material_runas(false)
		e.z_index = 2
	j._lluvia.texture = runas[0]
	j._lluvia.amount = 70
	j._lluvia.lifetime = 2.6
	j._lluvia.one_shot = true
	j._lluvia.emitting = false
	j._lluvia.explosiveness = 0.85
	j._lluvia.position = Vector2(0, VeloConst.CENTRO_Y)
	j._lluvia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	j._lluvia.process_material = _material_runas(true)
	j._lluvia.z_index = 4


func _material_runas(lluvia: bool) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 95.0 if lluvia else 85.0
	m.direction = Vector3(0, -1, 0)
	m.spread = 180.0 if lluvia else 70.0
	m.initial_velocity_min = 25.0 if lluvia else 6.0
	m.initial_velocity_max = 90.0 if lluvia else 22.0
	m.gravity = Vector3(0, 70.0, 0) if lluvia else Vector3(0, -6.0, 0)
	m.scale_min = 0.10
	m.scale_max = 0.2
	m.angle_min = -30.0
	m.angle_max = 30.0
	m.angular_velocity_min = -40.0
	m.angular_velocity_max = 40.0
	var g := Gradient.new()
	# runas blancas como la jefa
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95), Color(0.96, 0.93, 0.98, 0.7), Color(0.9, 0.86, 0.94, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.65, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	return m
