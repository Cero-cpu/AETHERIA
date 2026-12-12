class_name EfectosCine
extends RefCounted
## Efectos estáticos para secuencias de capítulo.

## Sacude la cámara (offset aleatorio decreciente) durante `dur` segundos.
static func sacudir(cam: Camera2D, intensidad: float, dur: float) -> void:
	if cam == null or not cam.is_inside_tree():
		return
	# Cámara del jugador (CamaraBase): usa el modelo de trauma, sin pelear por `offset`.
	if cam.has_method("sacudir_px"):
		cam.call("sacudir_px", intensidad, dur)
		return
	var base := cam.offset
	var tw := cam.create_tween()
	var pasos := maxi(int(dur / 0.04), 1)
	for i in pasos:
		var k := 1.0 - float(i) / pasos
		var d := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * intensidad * k
		tw.tween_property(cam, "offset", base + d, dur / pasos)
	tw.tween_property(cam, "offset", base, 0.04)

## Parpadea (alpha) los nodos CanvasItem de un grupo `veces` veces y los deja visibles u ocultos según `terminar_visible`.
static func parpadear_grupo(arbol: SceneTree, grupo: String, veces: int = 3, terminar_visible: bool = true) -> void:
	for i in veces:
		for n in arbol.get_nodes_in_group(grupo):
			if n is CanvasItem:
				n.modulate.a = 0.2
		await arbol.create_timer(0.1).timeout
		for n in arbol.get_nodes_in_group(grupo):
			if n is CanvasItem:
				n.modulate.a = 1.0
		await arbol.create_timer(0.1).timeout
	for n in arbol.get_nodes_in_group(grupo):
		if n is CanvasItem:
			n.visible = terminar_visible

## Tween suave del color de un CanvasModulate. Devuelve el Tween.
static func tween_canvas_modulate(cm: CanvasModulate, color: Color, dur: float) -> Tween:
	if cm == null or not cm.is_inside_tree():
		return null
	var tw := cm.create_tween()
	tw.tween_property(cm, "color", color, dur)
	return tw
