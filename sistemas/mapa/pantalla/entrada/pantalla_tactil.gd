class_name PantallaTactil
extends PantallaModulo
## Entrada táctil: un dedo arrastra, dos pellizcan; un toque sin moverse selecciona.

var _toques := {}            # índice -> posición (pantalla táctil)
var _dist_pellizco := 0.0
var _movido := 0.0


func reiniciar() -> void:
	_toques.clear()


## Devuelve true si el evento era táctil (y ya se consumió).
func evento(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		_toque(event)
	elif event is InputEventScreenDrag:
		_arrastre(event)
	else:
		return false
	p.accept_event()
	return true


func _toque(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_toques[event.index] = event.position
		_movido = 0.0
		if _toques.size() == 2:
			var v: Array = _toques.values()
			_dist_pellizco = (v[0] as Vector2).distance_to(v[1])
	else:
		if _toques.size() == 1 and _movido < 12.0:
			p.seleccion.tocar(event.position)
		_toques.erase(event.index)


func _arrastre(event: InputEventScreenDrag) -> void:
	_toques[event.index] = event.position
	_movido += event.relative.length()
	if _toques.size() >= 2:
		var v: Array = _toques.values()
		var d := (v[0] as Vector2).distance_to(v[1])
		if _dist_pellizco > 0.0:
			p.cam.zoom_por(d / _dist_pellizco, ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5)
		_dist_pellizco = d
	else:
		p.cam.mover_pantalla(event.relative)
