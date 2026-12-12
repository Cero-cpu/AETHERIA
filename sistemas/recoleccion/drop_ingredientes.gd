class_name DropIngredientes
extends Node
## Hijo de un enemigo: al morir (signal enemigo_muerto del padre) suelta ingredientes.

const PICKUP := preload("res://sistemas/recoleccion/ingrediente_pickup.tscn")

## {id_ingrediente: probabilidad 0..1}
@export var tabla: Dictionary = {"mandragora": 0.5, "musgo_lunar": 0.5}

func _ready() -> void:
	var p := get_parent()
	if p and p.has_signal("enemigo_muerto"):
		p.connect("enemigo_muerto", _soltar, CONNECT_ONE_SHOT)

func _soltar() -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	var pos := p.global_position
	var raiz := get_tree().current_scene
	var n := 0
	for id in tabla:
		if randf() <= float(tabla[id]):
			var pk := PICKUP.instantiate()
			pk.id = id
			pk.position = pos + Vector2(n * 24.0 - 12.0, -20.0)
			raiz.add_child.call_deferred(pk)
			n += 1
