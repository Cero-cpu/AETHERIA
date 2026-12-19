class_name PlazaModulo
extends RefCounted
## Base de los módulos de la plaza (escenas 5 y 6): guarda al director (dueño) y comprueba que sigue vivo.

var d: DirectorE5Plaza


func _init(dueno: DirectorE5Plaza) -> void:
	d = dueno


## true mientras el director existe y está en el árbol (tras cada await hay que comprobarlo).
func vivo() -> bool:
	return is_instance_valid(d) and d.is_inside_tree()
