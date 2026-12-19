class_name PlazaSuelo
extends PlazaModulo
## Ajustes del suelo de la plaza al cargar: adoquín y muros invisibles de borde.


## El suelo de la plaza usaba el tile plano antiguo (fuente 0); el resto de Lumenar usa el adoquín (fuente 2).
## Se cambia al cargar, con el mismo patrón de tablero que e4, para no tocar la escena del editor.
func adoquinar() -> void:
	for n in d.get_tree().get_nodes_in_group("tilemap"):
		var capa := n as TileMapLayer
		if capa == null or capa.name != "Suelo":
			continue
		for c in capa.get_used_cells():
			var at := capa.get_cell_atlas_coords(c)
			if capa.get_cell_source_id(c) == 0 and at.x in [8, 9] and at.y in [0, 1]:
				capa.set_cell(c, 2, Vector2i(posmod(c.x + c.y, 2), 0 if c.y == 0 else 1))


## Muros invisibles permanentes en los extremos del suelo: sin ellos el personaje se cae por el borde.
func muros_de_borde() -> void:
	var suelo := d.get_node_or_null("../tilemaplayers/Suelo") as TileMapLayer
	if suelo == null:
		return
	var rect := suelo.get_used_rect()
	var tam := float(suelo.tile_set.tile_size.x) if suelo.tile_set else 16.0
	for x in [rect.position.x * tam - 8.0, rect.end.x * tam + 8.0]:
		var b := PlazaMuro.crear(x)
		b.name = "MuroBorde"
		suelo.get_parent().get_parent().add_child.call_deferred(b)
