extends RefCounted
## Zona segura para movil (notch, esquinas redondeadas, barras del sistema).
## Uso: const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd"); ZonaSegura.vincular(control)  -> el Control (a pantalla completa) deja de ocupar las zonas no seguras
## y se reajusta solo al cambiar el tamano de la ventana. Unidades: las del canvas (viewport base 1152x648).

## Margen minimo en movil aunque el sistema no informe de zona segura (esquinas redondeadas).
const MARGEN_MIN_MOVIL := 14.0
## Para probar en PC: Vector4(izq, arriba, der, abajo) en unidades del canvas. (0,0,0,0) = desactivado.
static var simulada := Vector4.ZERO

static func _es_movil() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

## Margenes (izq, arriba, der, abajo) en unidades del canvas del viewport indicado.
static func margenes(vp: Viewport) -> Vector4:
	if simulada != Vector4.ZERO:
		return simulada
	var m := Vector4.ZERO
	var win := vp.get_window()
	if win == null:
		return m
	var tam_px := Vector2(win.size)
	var visible := vp.get_visible_rect().size
	if tam_px.x <= 0.0 or tam_px.y <= 0.0 or visible.x <= 0.0:
		return m
	var k := Vector2(visible.x / tam_px.x, visible.y / tam_px.y)   # px de ventana -> unidades de canvas
	if _es_movil():
		var seg := Rect2(DisplayServer.get_display_safe_area())
		var pantalla := Rect2(DisplayServer.screen_get_position(win.current_screen), DisplayServer.screen_get_size(win.current_screen))
		var ventana := Rect2(Vector2(win.position), tam_px)
		var util := ventana.intersection(seg) if seg.size.x > 0.0 else ventana
		if util.size.x <= 0.0 or util.size.y <= 0.0:
			util = ventana
		if pantalla.size.x > 0.0:
			m = Vector4(util.position.x - ventana.position.x, util.position.y - ventana.position.y,
				ventana.end.x - util.end.x, ventana.end.y - util.end.y)
			m = Vector4(m.x * k.x, m.y * k.y, m.z * k.x, m.w * k.y)
		m = Vector4(maxf(m.x, MARGEN_MIN_MOVIL), maxf(m.y, MARGEN_MIN_MOVIL * 0.5),
			maxf(m.z, MARGEN_MIN_MOVIL), maxf(m.w, MARGEN_MIN_MOVIL * 0.5))
	return m

## Aplica los margenes como offsets a un Control con anclajes a pantalla completa.
static func aplicar(c: Control) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	var m := margenes(c.get_viewport())
	c.offset_left = m.x
	c.offset_top = m.y
	c.offset_right = -m.z
	c.offset_bottom = -m.w

## Aplica ahora y cada vez que cambie el tamano de la ventana.
static func vincular(c: Control) -> void:
	aplicar(c)
	var vp := c.get_viewport()
	if vp == null:
		return
	vp.size_changed.connect(func(): aplicar(c))
