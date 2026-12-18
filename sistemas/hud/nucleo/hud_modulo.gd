class_name HudModulo
extends RefCounted
## Base de los módulos del HUD: guarda al autoload Hud (dueño) para acceder a la raíz y a los demás módulos.

var h: HudPrincipal


func _init(dueno: HudPrincipal) -> void:
	h = dueno
