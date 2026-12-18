class_name HudMarcoAviso
extends RefCounted
## Marco de aviso del panel de indicación (dibujado sobre el contenedor).


## PixelLab: dibujado sobre el propio contenedor `c`, detrás de sus hijos:
## fondo oscuro translúcido con esquinas de plata y una gema a cada lado.
static func aplicar(c: Control) -> void:
	var esq: Texture2D = load(HudUtil.UI_JEFE + "aviso_esquina.png")
	var gema: Texture2D = load(HudUtil.UI_JEFE + "aviso_gema.png")
	c.draw.connect(func() -> void:
		var s := c.size
		c.draw_rect(Rect2(Vector2(2, 2), s - Vector2(4, 4)), Color(0.043, 0.031, 0.094, 0.82))
		var e := esq.get_size()
		c.draw_texture_rect(esq, Rect2(Vector2.ZERO, e), false)
		c.draw_texture_rect(esq, Rect2(Vector2(s.x, 0), Vector2(-e.x, e.y)), false)
		c.draw_texture_rect(esq, Rect2(Vector2(0, s.y), Vector2(e.x, -e.y)), false)
		c.draw_texture_rect(esq, Rect2(s, -e), false)
		var g := gema.get_size()
		c.draw_texture(gema, Vector2(-g.x * 0.5, (s.y - g.y) * 0.5).floor())
		c.draw_texture(gema, Vector2(s.x - g.x * 0.5, (s.y - g.y) * 0.5).floor()))
	c.resized.connect(c.queue_redraw)
