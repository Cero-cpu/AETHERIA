class_name VesperaDefinitivaNoche
extends RefCounted
## Dominio de la Noche: overlay oscuro con foco de luz sobre Vespera.

const ShaderNoche = preload("res://personajes/reinos/lumenar/vespera/oscuridad_noche_vespera.gdshader")

var m: MecanicaDefinitivaVespera
var canvas: CanvasLayer = null
var color_rect: ColorRect = null
var material: ShaderMaterial = null
var tween: Tween = null


func _init(mecanica: MecanicaDefinitivaVespera) -> void:
	m = mecanica


func activar() -> void:
	limpiar()
	canvas = CanvasLayer.new()
	canvas.layer = 9

	var back_buffer = BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	back_buffer.rect = Rect2(0, 0, 1920, 1080)
	canvas.add_child(back_buffer)

	color_rect = ColorRect.new()
	color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	material = ShaderMaterial.new()
	material.shader = ShaderNoche
	material.set_shader_parameter("intensidad_noche", 0.0)
	material.set_shader_parameter("radio_luz_vespera", 0.36)

	color_rect.material = material
	canvas.add_child(color_rect)

	actualizar_centro()

	var tree = m.personaje.get_tree()
	if tree and tree.root:
		tree.root.add_child(canvas)

		if tween and tween.is_valid():
			tween.kill()
		tween = m.personaje.create_tween()
		tween.tween_method(func(val: float):
			if material:
				material.set_shader_parameter("intensidad_noche", val)
		, 0.0, m.intensidad_oscuridad_noche, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func actualizar_centro() -> void:
	if not material or not is_instance_valid(m.personaje):
		return

	var p = m.personaje
	var centro_uv = Vector2(0.5, 0.5)
	var viewport = p.get_viewport()
	if viewport:
		var camara = viewport.get_camera_2d()
		if camara:
			var pos_pantalla = camara.get_screen_center_position()
			var offset_cam = p.global_position - pos_pantalla
			var size_pantalla = viewport.get_visible_rect().size
			if size_pantalla.x > 0 and size_pantalla.y > 0:
				centro_uv = (size_pantalla * 0.5 + offset_cam) / size_pantalla
				centro_uv.x = clampf(centro_uv.x, 0.0, 1.0)
				centro_uv.y = clampf(centro_uv.y, 0.0, 1.0)

	material.set_shader_parameter("centro_pantalla", centro_uv)


func limpiar() -> void:
	if is_instance_valid(canvas):
		canvas.queue_free()
		canvas = null
	color_rect = null
	material = null


func desvanecer() -> void:
	if material and is_instance_valid(m.personaje):
		var tree = m.personaje.get_tree()
		if tree:
			var tween_salida = m.personaje.create_tween()
			tween_salida.tween_method(func(val: float):
				if material:
					material.set_shader_parameter("intensidad_noche", val)
			, m.intensidad_oscuridad_noche, 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			tween_salida.finished.connect(limpiar)
		else:
			limpiar()
	else:
		limpiar()
