extends Node2D
## Runa que flota (tween en bucle) con halo violeta. Grupo "runas".
@export_range(1, 8) var variante := 1
@export var amplitud := 6.0
@export var duracion := 1.4

@onready var _flota: Node2D = $Flota
@onready var _sprite: Sprite2D = $Flota/Sprite2D

func _ready() -> void:
	add_to_group("runas")
	var ruta := "res://assets_externos/cap1/efectos/runas/runa_%d.png" % variante
	if ResourceLoader.exists(ruta):
		_sprite.texture = load(ruta)
	_flota.position.y = amplitud
	var t := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_flota, "position:y", -amplitud, duracion)
	t.tween_property(_flota, "position:y", amplitud, duracion)
