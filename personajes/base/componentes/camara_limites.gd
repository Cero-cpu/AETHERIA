class_name CamaraLimites
extends RefCounted
## Límites de la CamaraBase: calcula limit_* desde los tilemaps, el zoom mínimo y recorta el offset.

var c: CamaraBase


func _init(camara: CamaraBase) -> void:
	c = camara


## Zoom mínimo con el que la vista cabe dentro de limit_*. 0 si los límites aún no se calcularon.
func zoom_minimo() -> float:
	var ancho := float(c.limit_right - c.limit_left)
	var alto := float(c.limit_bottom - c.limit_top)
	if ancho <= 0.0 or alto <= 0.0 or ancho > 1000000.0 or alto > 1000000.0:
		return 0.0
	var vista := c.get_viewport_rect().size
	return maxf(vista.x / ancho, vista.y / alto)


func forzar_zoom_minimo() -> void:
	if not c.ajustar_zoom_a_limites:
		return
	var z := zoom_minimo()
	if z > 0.0 and c.zoom.x < z:
		c.zoom = Vector2(z, z)


## Godot aplica `offset` DESPUÉS de los límites: sin esto el look-ahead y el shake enseñarían el vacío en los bordes.
## Recorta el offset (base + look-ahead + shake) para que la vista siga dentro de limit_*.
func limitar_offset(deseado: Vector2) -> Vector2:
	var mitad := c.get_viewport_rect().size / c.zoom * 0.5
	var base := c.get_screen_center_position() - c.offset   # centro ya limitado, sin offset
	var lo := Vector2(c.limit_left - base.x + mitad.x, c.limit_top - base.y + mitad.y)
	var hi := Vector2(c.limit_right - base.x - mitad.x, c.limit_bottom - base.y - mitad.y)
	var r := deseado
	for i in 2:
		# Se limita también la base: si no, en el tope de la sala asoman camera_offset px de vacío.
		# Solo si la vista es más grande que la zona (l > h) no hay nada que recortar.
		r[i] = c.camera_offset[i] if lo[i] > hi[i] else clampf(deseado[i], lo[i], hi[i])
	return r


func fijar_limites() -> void:
	var tilemaps := c.get_tree().get_nodes_in_group(c.tilemap_group)
	var total: Rect2i
	var primero := true
	for mapa in tilemaps:
		if mapa is TileMapLayer:
			var usado: Rect2i = mapa.get_used_rect()
			if usado.size == Vector2i.ZERO:
				continue
			total = usado if primero else total.merge(usado)
			primero = false
	if primero:
		return
	var tam: Vector2i = (tilemaps[0] as TileMapLayer).tile_set.tile_size
	# Rectángulo total ocupado por los bloques, en píxeles.
	c.limit_left = total.position.x * tam.x
	c.limit_top = total.position.y * tam.y
	c.limit_right = total.end.x * tam.x
	c.limit_bottom = total.end.y * tam.y
