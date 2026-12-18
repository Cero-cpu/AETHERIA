class_name AvisoHud
extends PanelContainer
## Aviso breve ("Próximamente") bajo el objetivo: aparece, espera y se desvanece.

var _etiqueta := Label.new()
var _tween: Tween

func _init() -> void:
	theme_type_variation = &"CajaDorada"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_etiqueta.add_theme_font_size_override("font_size", 16)
	_etiqueta.add_theme_color_override("font_color", HudArte.DORADO)
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_etiqueta)
	modulate.a = 0.0

func mostrar(texto: String) -> void:
	_etiqueta.text = texto
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(1.4)
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
