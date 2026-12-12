extends Sprite2D
## Parpadeo suave de un halo aditivo (farol, hongo, ventana...).
@export var amplitud := 0.12
@export var velocidad := 2.0
var _base := 1.0
var _fase := 0.0

func _ready() -> void:
	_base = modulate.a
	_fase = randf() * TAU

func _process(delta: float) -> void:
	_fase += delta * velocidad
	modulate.a = _base * (1.0 - amplitud + amplitud * sin(_fase))
