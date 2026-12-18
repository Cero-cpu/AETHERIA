class_name VeloModulo
extends RefCounted
## Base de los módulos del Guardián del Velo: guarda al dueño y las esperas seguras
## (los módulos sobreviven al nodo mientras una corrutina espera, así que se comprueba su validez).

var j: GuardianVelo


func _init(dueno: GuardianVelo) -> void:
	j = dueno


func vivo() -> bool:
	return is_instance_valid(j) and j.is_inside_tree()


## La generación `g` sigue vigente: el jefe está en el árbol, activo y sin desintegrarse.
func valido(g: int) -> bool:
	return vivo() and g == j._gen and j.activo and not j._desintegrando


func espera(s: float, g: int) -> bool:
	await j.get_tree().create_timer(s, false).timeout
	return valido(g)
