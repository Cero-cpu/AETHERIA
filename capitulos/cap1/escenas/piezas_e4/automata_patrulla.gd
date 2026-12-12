extends Node2D
## Autómata mensajero: va y viene por la calle cargando una caja. Grupo "automatas".
@export var x_min := 100.0
@export var x_max := 400.0
@export var velocidad := 26.0
@export var pausa := 1.2

var _dir := 1.0
var _pausado := 0.0
var _detenido := false
var _t := 0.0

@onready var _ruedas: Node2D = $Ruedas
@onready var _cuerpo: Node2D = $Cuerpo

func _ready() -> void:
	add_to_group("automatas")
	_dir = 1.0 if randf() > 0.5 else -1.0

func detener() -> void:
	_detenido = true

func _process(delta: float) -> void:
	_t += delta
	if _detenido:
		_cuerpo.position.x = sin(_t * 60.0) * 0.4   # tiembla
		return
	_cuerpo.position.x = 0.0
	if _pausado > 0.0:
		_pausado -= delta
		_cuerpo.position.y = 0.0
		return
	position.x += _dir * velocidad * delta
	if position.x >= x_max or position.x <= x_min:
		position.x = clampf(position.x, x_min, x_max)
		_dir = -_dir
		_pausado = pausa
	scale.x = _dir
	for r in _ruedas.get_children():
		r.rotation += _dir * delta * velocidad * 0.33
	_cuerpo.position.y = -absf(sin(_t * 9.0)) * 0.8
