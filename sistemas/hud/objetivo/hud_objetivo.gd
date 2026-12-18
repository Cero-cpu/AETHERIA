class_name HudObjetivo
extends HudModulo
## Zona superior del HUD: panel de objetivo (rombo dorado, texto, tachado al completarse) y su caja contenedora.

var caja: VBoxContainer
var panel: Control
var lbl: Label
var marca: TextureRect
var linea_tachado: ColorRect
var completo := false
var _tween: Tween
var _rombo_dorado: Texture2D
var _rombo_teal: Texture2D


func construir() -> void:
	_rombo_dorado = HudArte.tex_ui("decoracion/x2/rombo_dorado.png")
	_rombo_teal = HudArte.tex_ui("decoracion/x2/rombo_teal.png")
	HudObjetivoVista.construir(self, h._contenido)
	h.conv.construir(caja)


## Oculta los avisos y vuelve el HUD a su estado inicial (al activar con un jugador nuevo).
func reiniciar() -> void:
	h.ind.ocultar()
	h.jefe.ocultar()
	h.inter.ocultar()
	h.conv.ocultar()
	panel.visible = false


func mostrar(texto: String) -> void:
	completo = false
	if _tween and _tween.is_valid():
		_tween.kill()
	lbl.text = texto
	# texto largo: se parte en líneas para no invadir el panel de Vespera
	var ancho := lbl.get_theme_font("font").get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if ancho > 290.0 else TextServer.AUTOWRAP_OFF
	lbl.custom_minimum_size.x = 290.0 if ancho > 290.0 else 0.0
	lbl.modulate = Color.WHITE
	linea_tachado.anchor_right = 0.0
	marca.texture = _rombo_dorado
	panel.modulate.a = 0.0
	panel.visible = true
	_tween = h.create_tween()
	_tween.tween_property(panel, "modulate:a", 1.0, 0.4)
	_tween.tween_interval(HudUtil.SEG_ATENUAR)   # ya leído: se aparta para no tapar el juego
	var en_jefe := h.jefe.panel != null and h.jefe.panel.visible
	_tween.tween_property(panel, "modulate:a", 0.0 if en_jefe else HudUtil.ALFA_ATENUADO, 0.6)


func completar() -> void:
	if not panel.visible:
		return
	completo = true
	if _tween and _tween.is_valid():
		_tween.kill()
	panel.modulate.a = 1.0
	marca.texture = _rombo_teal
	var t := h.create_tween()
	_tween = t
	t.tween_property(linea_tachado, "anchor_right", 1.0, 0.35)
	t.parallel().tween_property(lbl, "modulate", Color(0.55, 0.9, 0.85, 0.6), 0.35)
	t.tween_interval(1.1)
	t.tween_property(panel, "modulate:a", 0.0, 0.45)
	t.tween_callback(func():
		if completo:
			panel.visible = false)
