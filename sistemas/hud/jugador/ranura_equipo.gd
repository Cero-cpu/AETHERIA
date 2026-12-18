class_name RanuraEquipo
extends Control
## Ranura de la columna de equipo: activa (retrato + mini barra de vida) o bloqueada (sprite con silueta y candado).

signal pulsada

const LADO := 48.0

var activa := false
var _vida: BarraHud

func _init(tex: Texture2D = null) -> void:
	activa = tex != null
	custom_minimum_size = Vector2(LADO, LADO + 8.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if activa else Control.MOUSE_FILTER_STOP
	if activa:
		add_child(RetratoCircular.new(tex, LADO))
		_vida = BarraHud.new(LADO - 8.0, 10.0, "vida", 1)
		_vida.position = Vector2(4, LADO - 1.0)
		add_child(_vida)
	else:
		var s := HudArte.sprite("ranura_bloqueada", false)
		s.custom_minimum_size = Vector2(LADO, LADO)
		s.size = Vector2(LADO, LADO)
		add_child(s)

func poner_vida(f: float) -> void:
	if _vida:
		_vida.poner(f)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		pulsada.emit()
		accept_event()
