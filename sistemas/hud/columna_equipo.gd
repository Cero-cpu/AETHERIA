class_name ColumnaEquipo
extends VBoxContainer
## Columna de equipo en el borde derecho: Vespera activa + 3 ranuras bloqueadas (futuro gacha).

signal bloqueada_pulsada

const RETRATO := "res://sistemas/dialogue_system/portraits/Vespera/seria.png"

var _activa: RanuraEquipo

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	_activa = RanuraEquipo.new(load(RETRATO) as Texture2D)
	add_child(_activa)
	for i in 3:
		var r := RanuraEquipo.new()
		r.pulsada.connect(bloqueada_pulsada.emit)
		add_child(r)

func poner_vida(v: float, m: float) -> void:
	_activa.poner_vida(v / maxf(m, 1.0))
