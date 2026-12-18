class_name GoblinEfectos
extends RefCounted
## Efectos visuales del Goblin: shader de blanqueado al golpe y squash & stretch.

const ShaderHitFlash = preload("res://personajes/reinos/sylvaneth/enemigos/goblin/hit_flash_goblin.gdshader")

var g: Goblin
var escala_inicial: Vector2 = Vector2.ONE
var _tween_deformacion: Tween = null


func _init(dueno: Goblin) -> void:
	g = dueno


## Instala el ShaderMaterial de hit flash (bordes blancos) en el sprite.
func preparar() -> void:
	if g.animated_sprite:
		escala_inicial = g.animated_sprite.scale
	g.material_hit = ShaderMaterial.new()
	g.material_hit.shader = ShaderHitFlash
	g.material_hit.set_shader_parameter("flash_fuerza", 0.0)
	g.material_hit.set_shader_parameter("color_flash", Color(1.0, 1.0, 1.0, 1.0))
	g.material_hit.set_shader_parameter("grosor_borde", 3.5)
	if g.animated_sprite:
		g.animated_sprite.material = g.material_hit


func blanquear() -> void:
	if not g.material_hit:
		return
	g.material_hit.set_shader_parameter("flash_fuerza", 1.0)
	if g.get_tree():
		var tween := g.create_tween()
		tween.tween_method(_poner_flash, 1.0, 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _poner_flash(val: float) -> void:
	if g.material_hit:
		g.material_hit.set_shader_parameter("flash_fuerza", val)


func deformar_golpe() -> void:
	var sprite := g.animated_sprite
	if not sprite:
		return
	# Que la escala no se corrompa ni se acumulen tweens
	if _tween_deformacion and _tween_deformacion.is_valid():
		_tween_deformacion.kill()
	sprite.scale = escala_inicial
	var estirada := escala_inicial * Vector2(0.76, 1.32)   # estiramiento vertical de impacto
	var aplastada := escala_inicial * Vector2(1.22, 0.78)   # aplastamiento horizontal al rebotar
	_tween_deformacion = g.create_tween()
	_tween_deformacion.tween_property(sprite, "scale", estirada, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_deformacion.tween_property(sprite, "scale", aplastada, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween_deformacion.tween_property(sprite, "scale", escala_inicial, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
