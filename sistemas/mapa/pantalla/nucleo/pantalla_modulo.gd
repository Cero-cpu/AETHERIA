class_name PantallaModulo
extends RefCounted
## Base de los módulos de la pantalla de mapa: guarda a la PantallaMapa (dueña) para acceder a su estado.

var p: PantallaMapa


func _init(duena: PantallaMapa) -> void:
	p = duena
