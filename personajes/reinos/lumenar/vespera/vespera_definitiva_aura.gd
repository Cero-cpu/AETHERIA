class_name VesperaDefinitivaAura
extends RefCounted
## Aura mística de la definitiva: material del sprite, tweens de carga y apagado.

const ShaderDefinitiva = preload("res://personajes/reinos/lumenar/vespera/aura_definitiva_vespera.gdshader")

var m: MecanicaDefinitivaVespera
var material: ShaderMaterial
var material_original: Material = null


func _init(mecanica: MecanicaDefinitivaVespera) -> void:
	m = mecanica


func crear_material() -> void:
	material = ShaderMaterial.new()
	material.shader = ShaderDefinitiva
	material.set_shader_parameter("activo", 0.0)
	material.set_shader_parameter("intensidad", 1.2)
	material.set_shader_parameter("velocidad", 2.5)
	material.set_shader_parameter("grosor_aura", 3.0)
	material.set_shader_parameter("color_nucleo", Color(0.98, 0.88, 1.0, 1.0))
	material.set_shader_parameter("color_intenso", Color(0.78, 0.12, 1.0, 1.0))
	material.set_shader_parameter("color_aura", Color(0.48, 0.02, 0.92, 1.0))
	material.set_shader_parameter("color_borde", Color(0.18, 0.0, 0.48, 1.0))
	material.set_shader_parameter("color_destello", Color(1.0, 0.45, 0.98, 1.0))


func encender() -> void:
	material_original = m.personaje.animated_sprite.material
	m.personaje.animated_sprite.material = material


func iniciar_parametros() -> void:
	material.set_shader_parameter("activo", 1.0)
	material.set_shader_parameter("progreso_ult", 0.0)


func animar_carga(duracion: float) -> void:
	var tween := m.personaje.create_tween().set_parallel(true)
	tween.tween_method(func(val: float): material.set_shader_parameter("intensidad", val),
		1.5, m.intensidad_maxima, duracion * 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(val: float): material.set_shader_parameter("grosor_aura", val),
		3.0, m.grosor_aura_maximo, duracion * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(val: float): material.set_shader_parameter("destellos_fuerza", val),
		1.0, m.destellos_maximos, duracion * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func apagar() -> void:
	var p = m.personaje
	if not (p and p.animated_sprite and p.animated_sprite.material == material):
		return
	var sprite = p.animated_sprite
	var tree = p.get_tree()
	if tree:
		var tween = p.create_tween()
		tween.tween_method(func(val: float): material.set_shader_parameter("activo", val), 1.0, 0.0, 0.15)
		tween.finished.connect(func():
			if sprite and sprite.material == material:
				sprite.material = material_original
		)
	else:
		sprite.material = material_original
