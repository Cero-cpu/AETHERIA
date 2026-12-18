extends Sprite2D
## Reproduce en bucle los cuadros de una hoja horizontal (hframes) a `fps` cuadros por segundo.
@export var fps := 8.0
var _t := 0.0

func _ready() -> void:
	frame = randi() % hframes

func _process(delta: float) -> void:
	_t += delta
	if _t >= 1.0 / fps:
		_t = 0.0
		frame = (frame + 1) % hframes
