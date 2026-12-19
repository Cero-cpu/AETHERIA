class_name PlazaEstados
extends PlazaModulo
## Estados de la plaza al reanudar (tras el jefe o capítulo terminado) y apagado de la energía de la ciudad.


## Plaza tras el jefe: barrera oculta, civiles huidos y (opcional) energía apagada.
func tras_jefe(energia_apagada := true) -> void:
	d.barrera.visible = false
	for c in d._casa:
		c.visible = false
		c.global_position.x = d.civiles.destino_huida(c)
	if energia_apagada:
		apagar_energia(true)


## Capítulo ya terminado: plaza en calma, sin jefe ni Kaelen.
func libre() -> void:
	d.barrera.visible = false
	d.grieta.visible = false
	for c in d._casa:
		c.visible = true
	Mundo.habilitar_punto("cp_e5_fuente", true)


func apagar_energia(apagar: bool) -> void:
	var color := Color(0.28, 0.28, 0.4, 1.0) if apagar else Color.WHITE
	var dur := 1.2 if apagar else 3.0
	for grupo in ["fuentes", "runas", "luces_ciudad"]:
		for n in d.get_tree().get_nodes_in_group(grupo):
			if n is CanvasItem:
				d.create_tween().tween_property(n, "modulate", color, dur)
