class_name VenasOverlay
extends AnimatedSprite2D

# Capa superior que copia animación/frame/espejo del sprite base y le pinta
# el shader de venas plateadas. Se hace como capa (no sustituyendo el material)
# para no pisar el shader de hit flash que cada enemigo ya instala en su sprite.

const ShaderVenas = preload("res://capitulos/cap1/enemigos/venas_plateadas.gdshader")

var base: AnimatedSprite2D
var material_venas: ShaderMaterial
var material_hit: ShaderMaterial = null # si se asigna, la capa se oculta durante el flash

static func aplicar(sprite_base: AnimatedSprite2D, params: Dictionary, mat_hit: ShaderMaterial = null) -> VenasOverlay:
	if sprite_base == null:
		return null
	var o := VenasOverlay.new()
	o.name = "Venas"
	o.base = sprite_base
	o.material_hit = mat_hit
	o.sprite_frames = sprite_base.sprite_frames
	o.texture_filter = sprite_base.texture_filter
	o.material_venas = ShaderMaterial.new()
	o.material_venas.shader = ShaderVenas
	for k in params:
		o.material_venas.set_shader_parameter(k, params[k])
	o.material = o.material_venas
	sprite_base.add_child(o)
	return o

func _process(_delta: float) -> void:
	if base == null or not is_instance_valid(base):
		return
	if animation != base.animation:
		animation = base.animation
	frame = base.frame
	flip_h = base.flip_h
	material_venas.set_shader_parameter("flip", -1.0 if flip_h else 1.0)
	if material_hit:
		var f = material_hit.get_shader_parameter("flash_fuerza")
		visible = f == null or float(f) < 0.02
