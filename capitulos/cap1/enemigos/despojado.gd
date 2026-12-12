class_name Despojado
extends Goblin

# Despojado: criatura vaciada por el Velo. Más grande (escala en escena),
# venas al máximo, muy desaturado y ojos vacíos.

func _ready() -> void:
	super._ready()
	VenasOverlay.aplicar(animated_sprite, {
		"intensidad": 1.0,
		"desaturacion": 0.8,
		"escala_vena": 0.045,
		"oscurecer_ojos": 1.0,
		"ojos_pos": Vector2(2.0, -62.0),
		"ojos_radio": 16.0,
		"velocidad_pulso": 3.0,
	}, material_hit)
