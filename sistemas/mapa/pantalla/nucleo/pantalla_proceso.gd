class_name PantallaProceso
extends PantallaModulo
## Lógica por fotograma con el mapa abierto: cierres automáticos, pulso, teclado y suavizado de cámara.


func actualizar(delta: float) -> void:
	# Se cierra si desaparece el jugador (cambio de escena) o si el menú de pausa toma el control.
	var hud := p.hud()
	if not is_instance_valid(hud.get("jugador")) or not hud.visible:
		p.cerrar()
		return
	if Pausa.esta_pausado():
		p.cerrar(false)
		return
	p.pulso = fmod(p.pulso + delta / 1.2, 1.0)
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("mapa"):
		p.cerrar()
		return
	p.teclado.actualizar(delta)
	p.cam.suavizar(delta)
	p.lienzo.queue_redraw()


func puede_abrir() -> bool:
	var h := p.hud()
	if not h.visible or DialogueManager.is_active or SceneManager.cambiando or Pausa.esta_pausado():
		return false
	var j = h.get("jugador")
	return is_instance_valid(j) and not j.is_dead and not j.entrada_bloqueada


## Esc con el mapa abierto: cierra y no deja que Pausa lo reciba.
func esc_cierra(event: InputEvent) -> void:
	if p.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		p.cerrar()
		p.get_viewport().set_input_as_handled()
