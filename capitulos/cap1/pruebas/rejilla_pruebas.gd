extends Node2D
## Cuadrícula y reglas de la sala de pruebas: líneas cada 16 px, marcas fuertes cada 64 px y alturas numeradas.

func _draw() -> void:
	var sala := get_parent()
	var ancho: int = sala.ANCHO
	var alto: int = sala.ALTO
	var celda: int = sala.CELDA
	var fuente: Font = ThemeDB.fallback_font
	var x := -ancho / 2
	while x <= ancho / 2:
		var fuerte := (x % (celda * 4)) == 0
		draw_line(Vector2(x, -alto), Vector2(x, 0), sala.GRIS_FUERTE if fuerte else sala.GRIS, 1.0)
		if fuerte and x % 128 == 0:
			draw_string(fuente, Vector2(x + 3, 14), "%d" % x, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, sala.TINTA)
		x += celda
	var y := 0
	while y <= alto:
		var fuerte := (y % (celda * 4)) == 0
		draw_line(Vector2(-ancho / 2, -y), Vector2(ancho / 2, -y), sala.GRIS_FUERTE if fuerte else sala.GRIS, 1.0)
		if y % 32 == 0 and y > 0:
			for xr in [-ancho / 2 + 6, ancho / 2 - 40]:
				draw_string(fuente, Vector2(xr, -y - 2), "%d px" % y, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, sala.TINTA)
		y += celda
	# línea de suelo
	draw_line(Vector2(-ancho / 2, 0), Vector2(ancho / 2, 0), sala.TINTA, 2.0)
	# etiquetas de las plataformas de referencia
	for p in sala.PLATAFORMAS:
		draw_string(fuente, Vector2(p[0] - 20, -p[1] - 10), "%d px" % p[1], HORIZONTAL_ALIGNMENT_CENTER, 40, 10, sala.TINTA)
