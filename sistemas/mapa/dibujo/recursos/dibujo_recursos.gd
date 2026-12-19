class_name DibujoRecursos
extends RefCounted
## Texturas y paneles de 9 trozos del mapa, con caché por escala de UI (ux 1 = minimapa, 2 = pantalla grande).

static var _estilos: Dictionary = {}
static var _texturas: Dictionary = {}


static func tex(nombre: String, ux: int) -> Texture2D:
	var clave := nombre + str(ux)
	if not _texturas.has(clave):
		var ruta := DibujoMapa.M + nombre + (".png" if ux >= 2 else "_mini.png")
		if nombre == "puerta" or nombre == "jugador" or nombre.begins_with("icono_"):
			_texturas[clave] = load(ruta)
		else:
			_texturas[clave] = load(DibujoMapa.M + nombre + ".png")
	return _texturas[clave]


## Panel de 9 trozos con los márgenes del arte (x1: 6/6/6/8, x2: el doble).
static func estilo(nombre: String, ux: int) -> StyleBoxTexture:
	var clave := nombre + str(ux)
	if not _estilos.has(clave):
		var sb := StyleBoxTexture.new()
		var carpeta := DibujoMapa.P if ux < 2 else DibujoMapa.P + "x2/"
		sb.texture = load(carpeta + nombre + ".png")
		var m := 6.0 * float(ux)
		sb.texture_margin_left = m
		sb.texture_margin_right = m
		sb.texture_margin_top = m
		sb.texture_margin_bottom = m + (2.0 * float(ux) if nombre != "panel_hundido" and nombre != "panel_interior" else 0.0)
		if nombre == "panel_interior":
			sb.texture_margin_left = 3.0 * float(ux)
			sb.texture_margin_right = 3.0 * float(ux)
			sb.texture_margin_top = 3.0 * float(ux)
			sb.texture_margin_bottom = 3.0 * float(ux)
		_estilos[clave] = sb
	return _estilos[clave]


static func panel(ci: CanvasItem, nombre: String, rect: Rect2, ux: int, color := Color.WHITE) -> void:
	var sb := estilo(nombre, ux)
	sb.modulate_color = color
	sb.draw(ci.get_canvas_item(), rect)
