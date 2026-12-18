class_name HudInteractuar
extends HudModulo
## Botón redondo «USAR» con halo dorado pulsante, sobre los botones de acción.

var btn: Button
var halo: TextureRect
var objetivo_actual: Node = null
var _tween: Tween


func construir() -> void:
	# Botón redondo del pack (x3 = 96 px, objetivo táctil cómodo) con halo dorado, sobre los botones de acción.
	var lado := 96.0
	btn = Button.new()
	btn.theme_type_variation = &"BotonRedondo"
	btn.text = "USAR"
	btn.custom_minimum_size = Vector2(lado, lado)
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = -(lado + 34)
	btn.offset_right = -34
	btn.offset_top = -(lado + 330)   # por encima de la columna de botones de accion (techo en -315)
	btn.offset_bottom = -330
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 20)
	btn.pressed.connect(_on_pulsado)
	btn.visible = false
	h._contenido.add_child(btn)
	halo = TextureRect.new()
	halo.texture = load(HudUtil.HALO_DORADO)
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	halo.set_anchors_preset(Control.PRESET_FULL_RECT)
	halo.offset_left = -26
	halo.offset_top = -26
	halo.offset_right = 26
	halo.offset_bottom = 26
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.show_behind_parent = true
	btn.add_child(halo)


func mostrar(objetivo: Node) -> void:
	objetivo_actual = objetivo
	if btn.visible:
		return
	btn.visible = true
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = h.create_tween().set_loops()
	_tween.tween_property(halo, "modulate:a", 0.25, 0.7)
	_tween.tween_property(halo, "modulate:a", 1.0, 0.7)


func ocultar() -> void:
	objetivo_actual = null
	btn.visible = false
	if _tween and _tween.is_valid():
		_tween.kill()


func _on_pulsado() -> void:
	if is_instance_valid(objetivo_actual) and objetivo_actual.has_method("interactuar"):
		objetivo_actual.interactuar()
