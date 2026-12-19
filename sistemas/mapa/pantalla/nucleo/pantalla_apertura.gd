class_name PantallaApertura
extends PantallaModulo
## Abrir y cerrar la pantalla de mapa: pausa del juego y botones táctiles del Hud.


func abrir() -> void:
	p.botones_ocultos = p.hud().pausar_botones_tactiles(true)
	p.textos.actualizar()
	p.seleccion.seleccionar("")
	p.tactil.reiniciar()
	p.raton.reiniciar()
	p.visible = true
	p.get_tree().paused = true
	p.cam.preparar()
	p.lienzo.queue_redraw()


func cerrar(reanudar: bool) -> void:
	p.visible = false
	if reanudar:
		p.get_tree().paused = false
	if p.botones_ocultos:
		p.hud().pausar_botones_tactiles(false)
	p.botones_ocultos = false
