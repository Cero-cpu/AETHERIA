class_name BotonRedondo
extends Control
## Boton circular del HUD hecho con sprites (disco dorado + icono). Se activa al soltar dentro del circulo.

signal pulsado

var _disco: TextureRect
var _apretado := false

func _init(icono := "", lado := 44.0) -> void:
	custom_minimum_size = Vector2(lado, lado)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_disco = HudArte.sprite("disco_boton")
	add_child(_disco)
	var ic := HudArte.sprite("icono_" + icono)
	ic.offset_left = lado * 0.2
	ic.offset_top = lado * 0.2
	ic.offset_right = -lado * 0.2
	ic.offset_bottom = -lado * 0.2
	add_child(ic)
	mouse_entered.connect(func() -> void: modulate = Color(1.25, 1.25, 1.25))
	mouse_exited.connect(func() -> void: modulate = Color.WHITE)
	resized.connect(func() -> void: pivot_offset = size * 0.5)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_apretado = true
			scale = Vector2(0.92, 0.92)
		elif _apretado:
			_apretado = false
			scale = Vector2.ONE
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				pulsado.emit()
		accept_event()
