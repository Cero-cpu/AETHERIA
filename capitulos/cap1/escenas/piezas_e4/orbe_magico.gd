extends Node2D
## Orbe de luz que orbita y se mece (pequeño acto mágico de un aprendiz).
@export var radio := 5.0
@export var velocidad := 2.2
var _t := 0.0

func _ready() -> void:
	_t = randf() * TAU

func _process(delta: float) -> void:
	_t += delta * velocidad
	for i in get_child_count():
		var h := get_child(i)
		if h is Node2D:
			var a := _t + i * PI
			h.position = Vector2(cos(a) * radio, sin(a) * radio * 0.45 + sin(_t * 0.7) * 1.5)
