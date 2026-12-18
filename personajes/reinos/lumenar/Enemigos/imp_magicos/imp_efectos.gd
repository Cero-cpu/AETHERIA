class_name ImpEfectos
extends RefCounted
## Efectos visuales del Imp: shader de blanqueado al golpe y squash & stretch.

const ShaderHitFlash = preload("res://personajes/reinos/lumenar/Enemigos/imp_magicos/hit_flash_imp.gdshader")

var i: ImpMagico
var escala_inicial: Vector2 = Vector2.ONE
var _tween_deformacion: Tween = null


func _init(dueno: ImpMagico) -> void:
	i = dueno


## Instala el ShaderMaterial de hit flash en el sprite.
func preparar() -> void:
	if i.animated_sprite:
		escala_inicial = i.animated_sprite.scale
	i.material_hit = ShaderMaterial.new()
	i.material_hit.shader = ShaderHitFlash
	i.material_hit.set_shader_parameter("flash_fuerza", 0.0)
	i.material_hit.set_shader_parameter("color_flash", Color(1.0, 1.0, 1.0, 1.0))
	i.material_hit.set_shader_parameter("grosor_borde", 3.0)
	if i.animated_sprite:
		i.animated_sprite.material = i.material_hit


func blanquear() -> void:
	if not i.material_hit:
		return
	i.material_hit.set_shader_parameter("flash_fuerza", 1.0)
	if i.get_tree():
		var tween := i.create_tween()
		tween.tween_method(_poner_flash, 1.0, 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _poner_flash(val: float) -> void:
	if i.material_hit:
		i.material_hit.set_shader_parameter("flash_fuerza", val)


func deformar_golpe() -> void:
	var sprite := i.animated_sprite
	if not sprite:
		return
	if _tween_deformacion and _tween_deformacion.is_valid():
		_tween_deformacion.kill()
	sprite.scale = escala_inicial
	var estirada := escala_inicial * Vector2(0.78, 1.28)
	var aplastada := escala_inicial * Vector2(1.24, 0.80)
	_tween_deformacion = i.create_tween()
	_tween_deformacion.tween_property(sprite, "scale", estirada, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_deformacion.tween_property(sprite, "scale", aplastada, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween_deformacion.tween_property(sprite, "scale", escala_inicial, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
