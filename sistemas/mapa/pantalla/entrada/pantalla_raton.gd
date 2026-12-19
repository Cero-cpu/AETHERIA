class_name PantallaRaton
extends PantallaModulo
## Entrada de ratón: arrastrar mueve, rueda hace zoom, clic sin mover selecciona.

var _arrastrando := false
var _movido := 0.0


func reiniciar() -> void:
	_arrastrando = false


func evento(event: InputEvent) -> void:
	# Ratón real (los eventos emulados desde el táctil ya se trataron en PantallaTactil)
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		_boton(event)
		p.accept_event()
	elif event is InputEventMouseMotion and _arrastrando:
		_movido += event.relative.length()
		p.cam.mover_pantalla(event.relative)
		p.accept_event()


func _boton(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_arrastrando = true
				_movido = 0.0
			else:
				if _arrastrando and _movido < 6.0:
					p.seleccion.tocar(event.position)
				_arrastrando = false
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				p.cam.zoom_por(1.15, event.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				p.cam.zoom_por(1.0 / 1.15, event.position)
