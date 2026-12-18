class_name VesperaHabilidad1Overlay
extends RefCounted
## Onda de distorsión y desaturación a pantalla completa del chasquido temporal.

const ShaderParalisisScript = preload("res://personajes/reinos/lumenar/vespera/paralisis_tiempo_vespera.gdshader")

var m: MecanicaHabilidad1Vespera
var overlay_canvas: CanvasLayer = null
var color_rect_efecto: ColorRect = null
var material_shader: ShaderMaterial = null
var tween_efecto: Tween = null


func _init(mecanica: MecanicaHabilidad1Vespera) -> void:
	m = mecanica


func crear() -> void:
	# Limpiar overlay anterior si existiera
	limpiar()

	overlay_canvas = CanvasLayer.new()
	overlay_canvas.layer = 10 # Por encima del juego pero bajo la UI principal

	var back_buffer = BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	back_buffer.rect = Rect2(0, 0, 1920, 1080)
	overlay_canvas.add_child(back_buffer)

	color_rect_efecto = ColorRect.new()
	color_rect_efecto.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_rect_efecto.mouse_filter = Control.MOUSE_FILTER_IGNORE

	material_shader = ShaderMaterial.new()
	material_shader.shader = ShaderParalisisScript

	material_shader.set_shader_parameter("centro_pantalla", _centro_uv())
	material_shader.set_shader_parameter("progreso", 0.0)
	material_shader.set_shader_parameter("desaturacion", m.desaturacion_tiempo)
	material_shader.set_shader_parameter("brillo_relampago", 0.6)

	color_rect_efecto.material = material_shader
	overlay_canvas.add_child(color_rect_efecto)

	var tree = m.personaje.get_tree()
	if tree and tree.root:
		tree.root.add_child(overlay_canvas)


## Posición en pantalla (0.0 a 1.0) del personaje para centrar la onda.
func _centro_uv() -> Vector2:
	var centro_uv = Vector2(0.5, 0.5)
	if m.personaje:
		var viewport = m.personaje.get_viewport()
		if viewport:
			var camara = viewport.get_camera_2d()
			if camara:
				var pos_pantalla = camara.get_screen_center_position()
				var offset_cam = m.personaje.global_position - pos_pantalla
				var size_pantalla = viewport.get_visible_rect().size
				if size_pantalla.x > 0 and size_pantalla.y > 0:
					centro_uv = (size_pantalla * 0.5 + offset_cam) / size_pantalla
					centro_uv.x = clampf(centro_uv.x, 0.0, 1.0)
					centro_uv.y = clampf(centro_uv.y, 0.0, 1.0)
	return centro_uv


func animar() -> void:
	if not material_shader:
		return

	if tween_efecto and tween_efecto.is_valid():
		tween_efecto.kill()

	var personaje = m.personaje
	tween_efecto = personaje.create_tween()

	# Destello inicial de chasquido
	tween_efecto.tween_property(material_shader, "shader_parameter/brillo_relampago", 0.0, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Expansión de la onda de tiempo congelado
	var tween_onda = personaje.create_tween()
	tween_onda.tween_property(material_shader, "shader_parameter/progreso", 1.0, m.duracion_onda) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Desvanecimiento progresivo del efecto al finalizar la onda
	tween_onda.tween_property(material_shader, "shader_parameter/desaturacion", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tween_onda.finished.connect(limpiar)


func limpiar() -> void:
	if is_instance_valid(overlay_canvas):
		overlay_canvas.queue_free()
		overlay_canvas = null
	color_rect_efecto = null
	material_shader = null
