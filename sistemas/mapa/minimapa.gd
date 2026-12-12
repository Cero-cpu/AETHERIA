class_name Minimapa
extends Control
## Minimapa 180x110 centrado en el jugador. Se redibuja a 10 Hz. Al tocarlo se abre la pantalla de mapa.

signal pulsado

const ESCALA := 0.04
const TAM := Vector2(180, 110)

var por_jefe := false           # lo pone el Hud mientras hay barra de jefe
var boton: Control = null       # botón «Mapa» asociado: se oculta/muestra a la vez
var _pulso := 0.0
var _timer: Timer

func _ready() -> void:
	custom_minimum_size = TAM
	size = TAM
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_timer = Timer.new()
	_timer.wait_time = 0.1
	_timer.timeout.connect(_tick)
	add_child(_timer)
	_timer.start()
	Mundo.descubrimiento_cambiado.connect(queue_redraw)
	Mundo.sala_entrada.connect(func(_s): queue_redraw())
	_tick()

func _tick() -> void:
	_pulso = fmod(_pulso + 0.1 / 1.2, 1.0)
	var ver := not por_jefe and not DialogueManager.is_active
	visible = ver
	if boton != null:
		boton.visible = ver
	if ver:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		pulsado.emit()
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.12, 0.78), true)
	var j := get_tree().get_first_node_in_group("player") as Node2D
	var sala: String = Mundo.sala_actual
	if j != null and sala != "" and DatosMapa.salas().has(sala):
		var centro := DatosMapa.a_mapa(sala, j.global_position)
		var xf := Transform2D(0.0, Vector2(ESCALA, ESCALA), 0.0, size * 0.5 - centro * ESCALA)
		DibujoMapa.dibujar(self, xf, {"pulso": _pulso, "fuente": ThemeDB.fallback_font, "tam_fuente": 14})
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.38, 0.95, 0.9), false, 2.0)
