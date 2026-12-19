class_name PantallaDibujo
extends PantallaModulo
## Dibujo del lienzo: fondo, rejilla que se mueve con el mapa, salas (DibujoMapa) y viñeta.


func dibujar_lienzo() -> void:
	var vista := p.lienzo.size
	p.lienzo.draw_rect(Rect2(Vector2.ZERO, vista), PantallaConfig.FONDO)
	var zoom := p.cam.zoom
	p.xf = Transform2D(0.0, Vector2(zoom, zoom), 0.0, (vista * 0.5 - p.cam.centro * zoom).round())
	_rejilla(vista)
	if DatosMapa.cargar().is_empty():
		return
	DibujoMapa.dibujar_grande(p.lienzo, p.xf, {"cp_sel": p.sel, "pulso": p.pulso})
	DibujoMapa.nombres_grande(p.lienzo, p.xf, vista.x)
	_vineta(vista)


## Puntos de rejilla tenues que se mueven con el mapa (dan sensación de desplazamiento).
func _rejilla(vista: Vector2) -> void:
	var paso := 256.0 * p.cam.zoom
	while paso < 28.0:
		paso *= 2.0
	var o := Vector2(fposmod(p.xf.origin.x, paso), fposmod(p.xf.origin.y, paso))
	var c := Color(0.529, 0.682, 0.824, 0.12)
	var y := o.y
	while y < vista.y:
		var x := o.x
		while x < vista.x:
			p.lienzo.draw_rect(Rect2(Vector2(x, y).round(), Vector2(2, 2)), c)
			x += paso
		y += paso


## Oscurece los bordes para que la cabecera y el pie se lean sobre el mapa.
func _vineta(vista: Vector2) -> void:
	var alto := 110.0
	var fondo := PantallaConfig.FONDO
	for i in 8:
		var a := 0.09 * (1.0 - float(i) / 8.0)
		var h := alto * float(8 - i) / 8.0
		p.lienzo.draw_rect(Rect2(0, 0, vista.x, h), Color(fondo, a))
		p.lienzo.draw_rect(Rect2(0, vista.y - h * 0.6, vista.x, h * 0.6), Color(fondo, a))
