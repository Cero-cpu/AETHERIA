class_name RaijaOndaCorte
extends RefCounted
## Lanza la onda de corte del espadazo de Raija hacia el frente.

const ONDA_ESCENA = preload("res://personajes/reinos/lumenar/raija/onda_corte_raija.tscn")


static func lanzar(personaje: PersonajeBase, segundo_golpe: bool) -> void:
	var onda := ONDA_ESCENA.instantiate() as Area2D
	var padre := personaje.get_parent()
	if not onda or not padre:
		return
	var dir_x := personaje.facing_direction
	if dir_x == 0.0:
		dir_x = 1.0
	if "direccion" in onda:
		onda.set("direccion", Vector2(dir_x, 0.0))
	var desfase := Vector2(dir_x * 35.0, -18.0 if segundo_golpe else -10.0)
	onda.global_position = personaje.global_position + desfase
	# Por defecto apunta a la derecha; se invierte solo al mirar a la izquierda.
	onda.scale.x = -1.0 if dir_x < 0.0 else 1.0
	padre.add_child(onda)
