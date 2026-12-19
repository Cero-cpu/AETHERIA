class_name DibujoLeyenda
extends RefCounted
## Miniaturas de la leyenda de la pantalla de mapa.


## Miniatura de un elemento de la leyenda, dentro de un cuadro de 20x20 (todo con sprites).
static func icono(ci: CanvasItem, tipo: String) -> void:
	var c := Vector2(10, 10)
	match tipo:
		"actual":
			ci.draw_texture_rect(load(DibujoMapa.P + "panel_dorado.png"), Rect2(2, 2, 16, 16), false)
		"puerta":
			var t := DibujoRecursos.tex("puerta", 2)
			ci.draw_texture(t, c - t.get_size() * 0.5)
		"guardado", "tienda", "jefe", "inexplorado":
			ci.draw_texture(DibujoRecursos.tex("icono_" + tipo, 1), c - Vector2(8, 8))
		"jugador":
			ci.draw_texture(DibujoRecursos.tex("jugador", 1), c - Vector2(8, 8))
