class_name ImpCorrupto
extends ImpMagico

# Imp mágico corrompido por el Velo (vida x1.5 en escena, daño 10).

@export var intensidad_venas: float = 0.6
@export var desaturacion: float = 0.4

func _ready() -> void:
	super._ready()
	VenasOverlay.aplicar(animated_sprite, {
		"intensidad": intensidad_venas,
		"desaturacion": desaturacion,
		"escala_vena": 0.09,
		"escala_cristal": 0.3,
		"grosor_vena": 0.05,
		"oscurecer_ojos": 0.0,
		"velocidad_pulso": 2.5,
	}, material_hit)
