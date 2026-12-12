class_name RectSala
extends RefCounted
## Rect de una sala para el mapa: unión de los TileMapLayer del grupo "tilemap" (mismo criterio que camara_base.gd), en px de mundo.

## `raiz` puede no estar en el árbol (se usa transform local de cada capa respecto a la raíz).
static func calcular(raiz: Node) -> Rect2:
	var res := Rect2()
	var primero := true
	for n in raiz.find_children("*", "TileMapLayer", true, false):
		var capa := n as TileMapLayer
		if not capa.is_in_group("tilemap") or capa.tile_set == null:
			continue
		var ur := capa.get_used_rect()
		if ur.size == Vector2i.ZERO:
			continue
		var ts := Vector2(capa.tile_set.tile_size)
		var r := Rect2(Vector2(ur.position) * ts, Vector2(ur.size) * ts)
		r = _a_raiz(capa, raiz) * r
		res = r if primero else res.merge(r)
		primero = false
	return res

## Transform acumulado de `n` hasta `raiz` (sin incluir la de la raíz).
static func _a_raiz(n: Node2D, raiz: Node) -> Transform2D:
	var xf := Transform2D.IDENTITY
	var cur: Node = n
	while cur != null and cur != raiz:
		if cur is Node2D:
			xf = (cur as Node2D).transform * xf
		cur = cur.get_parent()
	return xf
