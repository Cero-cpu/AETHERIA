class_name VesperaDashFantasma
extends RefCounted
## Efectos visuales del dash de Vespera: material de velocidad y estela de fantasmas arcanos.

const ShaderDash = preload("res://personajes/reinos/lumenar/vespera/dash_vespera.gdshader")
const ShaderFantasma = preload("res://personajes/reinos/lumenar/vespera/dash_fantasma_vespera.gdshader")

var personaje: Node
var material_dash: ShaderMaterial
var material_original: Material = null


func _init(dueno: Node) -> void:
	personaje = dueno
	material_dash = ShaderMaterial.new()
	material_dash.shader = ShaderDash
	material_dash.set_shader_parameter("intensidad_glow", 1.8)
	material_dash.set_shader_parameter("aberracion_fuerza", 0.02)
	material_dash.set_shader_parameter("color_energia", Color(0.65, 0.1, 1.0, 1.0))
	material_dash.set_shader_parameter("color_borde", Color(0.3, 0.0, 0.8, 1.0))


func aplicar_material() -> void:
	if not personaje or not personaje.animated_sprite:
		return
	material_original = personaje.animated_sprite.material
	personaje.animated_sprite.material = material_dash
	# Dirección para la aberración del shader
	material_dash.set_shader_parameter("direccion_dash", Vector2(float(personaje.facing_direction), 0.0))


func restaurar_material() -> void:
	if personaje and personaje.animated_sprite:
		personaje.animated_sprite.material = material_original


func crear_fantasma() -> void:
	if not personaje or not personaje.animated_sprite:
		return

	var sprite: AnimatedSprite2D = personaje.animated_sprite
	if not sprite.sprite_frames or not sprite.sprite_frames.has_animation(sprite.animation):
		return

	var tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if not tex:
		return

	# Crear sprite fantasma en el mundo
	var fantasma = Sprite2D.new()
	fantasma.texture = tex
	fantasma.global_position = sprite.global_position
	fantasma.global_rotation = sprite.global_rotation
	fantasma.global_scale = sprite.global_scale
	fantasma.flip_h = sprite.flip_h
	fantasma.flip_v = sprite.flip_v
	fantasma.offset = sprite.offset
	fantasma.centered = sprite.centered

	# Shader de fantasma arcano morado
	var mat_fantasma = ShaderMaterial.new()
	mat_fantasma.shader = ShaderFantasma
	mat_fantasma.set_shader_parameter("color_fantasma", Color(0.5, 0.05, 0.85, 0.6))
	mat_fantasma.set_shader_parameter("alpha_base", 0.3)
	fantasma.material = mat_fantasma

	# Al padre del personaje para que quede estático mientras Vespera avanza
	var parent = personaje.get_parent()
	if parent:
		parent.add_child(fantasma)
	else:
		personaje.add_child(fantasma)

	# Desvanecer y destruir el fantasma
	var tween = fantasma.create_tween()
	tween.tween_property(fantasma, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(fantasma.queue_free)
