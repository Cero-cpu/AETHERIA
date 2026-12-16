extends Node2D
## Silueta de Kaelen (arte provisional): mira a la izquierda; halo plateado pulsante en el puño.

@onready var halo: Sprite2D = $Puno/Halo
@onready var luz: PointLight2D = $Puno/Luz
@onready var cuerpo: Node2D = $Cuerpo

var _bob: Tween

func _ready() -> void:
	var t := create_tween().set_loops()
	t.tween_method(_pulso, 0.0, 1.0, 0.9)
	t.tween_method(_pulso, 1.0, 0.0, 0.9)

func _pulso(v: float) -> void:
	halo.modulate.a = lerpf(0.35, 1.0, v)
	halo.scale = Vector2.ONE * lerpf(0.09, 0.15, v)   # brillo pequeño en el puño, sin tapar el sprite
	luz.energy = lerpf(0.25, 0.9, v)

## Camina (tween) hasta la x global indicada en `dur` s con un ligero balanceo.
func caminar_a(x: float, dur: float) -> Tween:
	if _bob:
		_bob.kill()
	_bob = create_tween().set_parallel(true)
	_bob.tween_property(self, "global_position:x", x, dur)
	var pasos := maxi(int(dur / 0.35), 1)
	var sub := create_tween()
	for i in pasos:
		sub.tween_property(cuerpo, "position:y", -0.8, 0.175)
		sub.tween_property(cuerpo, "position:y", 0.0, 0.175)
	return _bob
