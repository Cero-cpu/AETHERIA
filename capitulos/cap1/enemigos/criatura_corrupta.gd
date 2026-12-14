class_name CriaturaCorrupta
extends Goblin

# Goblin corrompido por el Velo: venas plateadas y algo desaturado.
# Vida x1.5 y daño x1.25 se aplican como overrides en la escena.

@export var intensidad_venas: float = 0.6
@export var desaturacion: float = 0.4
@export var escala_vena: float = 0.045
@export var oscurecer_ojos: float = 0.0

func _ready() -> void:
	super._ready()
	VenasOverlay.aplicar(animated_sprite, {
		"intensidad": intensidad_venas,
		"desaturacion": desaturacion,
		"escala_vena": escala_vena,
		"oscurecer_ojos": oscurecer_ojos,
		"ojos_pos": Vector2(2.0, -62.0),
		"ojos_radio": 16.0,
		"brillo_ojos": 1.0 - oscurecer_ojos,
		"velocidad_pulso": 2.0,
	}, material_hit)
