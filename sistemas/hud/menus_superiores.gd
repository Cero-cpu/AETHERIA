class_name MenusSuperiores
extends HBoxContainer
## Fila de botones redondos junto al minimapa: Mapa, Mochila, Invocar, Misiones y Ajustes.

signal mapa
signal ajustes
signal proximamente(texto: String)

const BOTONES: Array = [["mapa", "Mapa"], ["mochila", "Mochila"], ["invocar", "Invocar"], ["mision", "Misiones"], ["ajustes", "Ajustes"]]

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	for b in BOTONES:
		var btn := BotonRedondo.new(b[0], 44.0)
		btn.tooltip_text = b[1]
		btn.pulsado.connect(_al_pulsar.bind(b[0], b[1]))
		add_child(btn)

func _al_pulsar(id: String, nombre: String) -> void:
	match id:
		"mapa": mapa.emit()
		"ajustes": ajustes.emit()
		_: proximamente.emit("%s: próximamente" % nombre)
