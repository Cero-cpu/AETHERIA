class_name HudIndicacion
extends HudModulo
## Indicación inferior (o bajo el objetivo en móvil): panel con marco de aviso y pulso del botón táctil.

var panel: Control
var lbl: Label
var _tween_pulso: Tween
var _tween_alfa: Tween
var _boton_pulsado: Control = null


func construir() -> void:
	# Fila de ancho completo anclada abajo; el panel se centra dentro.
	var fila := HBoxContainer.new()
	fila.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fila.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.visible = false
	h._contenido.add_child(fila)
	panel = fila
	var marco := MarginContainer.new()
	for lado in ["left", "right"]:
		marco.add_theme_constant_override("margin_" + lado, 26)
	for lado in ["top", "bottom"]:
		marco.add_theme_constant_override("margin_" + lado, 9)
	marco.size_flags_vertical = Control.SIZE_SHRINK_END
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(marco)
	HudMarcoAviso.aplicar(marco)
	lbl = HudUtil.label("", 15)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marco.add_child(lbl)


func mostrar(texto_pc: String, texto_movil: String, accion: String = "") -> void:
	var tac := h.tactil
	lbl.text = texto_movil if tac.es_movil() else texto_pc
	# sobre los botones táctiles en móvil; más cerca del borde en PC
	var bt := tac.nodo_botones_moviles()
	var en_jefe: bool = h.jefe.panel != null and h.jefe.panel.visible
	if en_jefe:
		HudIndicacionPos.sobre_jefa(panel, h.jefe.panel)   # encima de la barra de la jefa, sin taparla
	elif tac.es_movil() or (bt != null and bt.visible):
		HudIndicacionPos.bajo_objetivo(panel, h.obj.caja)   # los botones táctiles ocupan la parte inferior
	else:
		HudIndicacionPos.abajo(panel)
	_animar_alfa(en_jefe)
	detener_pulso()
	if accion.is_empty():
		return
	var boton := tac.buscar_boton(accion)
	if boton:
		_boton_pulsado = boton
		_tween_pulso = h.create_tween().set_loops()
		_tween_pulso.tween_property(boton, "scale", Vector2(1.18, 1.18), 0.4)
		_tween_pulso.tween_property(boton, "scale", Vector2.ONE, 0.4)


func ocultar() -> void:
	panel.visible = false
	detener_pulso()


func detener_pulso() -> void:
	if _tween_pulso and _tween_pulso.is_valid():
		_tween_pulso.kill()
	if is_instance_valid(_boton_pulsado):
		_boton_pulsado.scale = Vector2.ONE
	_boton_pulsado = null


func _animar_alfa(en_jefe: bool) -> void:
	panel.modulate.a = 0.0
	panel.visible = true
	if _tween_alfa and _tween_alfa.is_valid():
		_tween_alfa.kill()
	_tween_alfa = h.create_tween()
	_tween_alfa.tween_property(panel, "modulate:a", 1.0, 0.3)
	_tween_alfa.tween_interval(HudUtil.SEG_ATENUAR)
	if en_jefe:   # en combate el aviso se va del todo: la pantalla queda para esquivar
		_tween_alfa.tween_property(panel, "modulate:a", 0.0, 0.6)
		_tween_alfa.tween_callback(func() -> void: panel.visible = false)
	else:
		_tween_alfa.tween_property(panel, "modulate:a", HudUtil.ALFA_ATENUADO, 0.6)
