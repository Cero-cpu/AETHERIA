extends CanvasLayer
## Autoload Hud. Interfaz construida por código (estilo fantasía oscura índigo/violeta/teal/dorado,
## a juego con la caja de diálogo). API pública estable: no cambiar firmas.

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")
const TEMA := "res://sistemas/ui_tema/tema_aetheria.tres"
const UI := "res://assets/ui/"
## Los paneles del pack son opacos: alfa que tenía el HUD anterior (se aplica con self_modulate).
const ALFA_PANEL := 0.8
const SEG_ATENUAR := 5.0 ## tras estos segundos, objetivo e indicación se vuelven semitransparentes
const ALFA_ATENUADO := 0.45
const UI_JEFE := "res://assets/ui/jefe/"
const ANCHO_JEFE := 560.0
const MARGEN_JEFE := 14.0 ## separación de la barra de la jefa con el borde inferior
const RETRATO := "res://sistemas/dialogue_system/portraits/Vespera/seria.png"
const HALO_DORADO := "res://assets/cap1/efectos/halo_dorado_64.png"
const HALO_VIOLETA := "res://assets/cap1/efectos/halo_violeta_64.png"
const HALO_TEAL := "res://assets/cap1/efectos/halo_teal_64.png"

const COLOR_TEXTO := Color(0.933, 0.965, 0.996, 1.0)
const COLOR_DORADO := Color(0.96, 0.8, 0.38, 1.0)
const COLOR_TEAL := Color(0.3, 0.88, 0.8, 1.0)

var jugador: PersonajeBase = null
var _objetivo_actual: Node = null

# Nodos
var _raiz: Control
var _contenido: Control          # se oculta en modo cine
var _b_vida: Dictionary
var _b_jefe: Dictionary
var _lbl_ingredientes: Label
var _panel_objetivo: Control
var _lbl_objetivo: Label
var _marca_objetivo: TextureRect
var _caja_sup: VBoxContainer
var _linea_tachado: ColorRect
var _panel_indicacion: Control
var _lbl_indicacion: Label
var _panel_jefe: Control
var _lbl_jefe: Label
var _panel_conv: PanelContainer
var _lbl_convergencia: Label
var _tex_rombo_dorado: Texture2D
var _tex_rombo_teal: Texture2D
var _fila_orbes: HBoxContainer
var _orbes: Array[Control] = []
var _conv_actual := 0
var _btn_interactuar: Button
var _halo_interactuar: TextureRect
var _tween_interactuar: Tween
var _franja_sup: ColorRect
var _franja_inf: ColorRect
var _destello: ColorRect
var _tween_indicacion: Tween
var _tween_objetivo: Tween
var _tween_ind_alfa: Tween
var _boton_pulsado: Control = null
var _objetivo_completo := false
var _minimapa: Minimapa
var _btn_mapa: Button
var _pantalla_mapa: PantallaMapa

func _ready() -> void:
	visible = false
	_construir()
	EstadoJuego.ingredientes_cambiados.connect(_on_ingredientes)
	EstadoJuego.habilidades_cambiadas.connect(_on_habilidades)
	_refrescar_ingredientes()

# ----------------------------------------------------------------------------
# API pública
# ----------------------------------------------------------------------------
func activar(p) -> void:
	desactivar()
	jugador = p
	visible = true
	if jugador:
		if not jugador.vida_cambiada.is_connected(_on_vida):
			jugador.vida_cambiada.connect(_on_vida)
		_on_vida(jugador.vida_actual, jugador.vida_maxima)
	ocultar_indicacion()
	ocultar_jefe()
	ocultar_boton_interactuar()
	_panel_conv.visible = false
	_conv_actual = 0
	_panel_objetivo.visible = false
	modo_cine(false)
	_refrescar_ingredientes()
	_on_habilidades(EstadoJuego.habilidades)

func desactivar() -> void:
	if is_instance_valid(jugador) and jugador.vida_cambiada.is_connected(_on_vida):
		jugador.vida_cambiada.disconnect(_on_vida)
	jugador = null
	visible = false

func mostrar_objetivo(texto: String) -> void:
	_objetivo_completo = false
	if _tween_objetivo and _tween_objetivo.is_valid():
		_tween_objetivo.kill()
	_lbl_objetivo.text = texto
	# texto largo: se parte en líneas para no invadir el panel de Vespera
	var ancho := _lbl_objetivo.get_theme_font("font").get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_lbl_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if ancho > 340.0 else TextServer.AUTOWRAP_OFF
	_lbl_objetivo.custom_minimum_size.x = 340.0 if ancho > 340.0 else 0.0
	_lbl_objetivo.modulate = Color.WHITE
	_linea_tachado.anchor_right = 0.0
	_marca_objetivo.texture = _tex_rombo_dorado
	_panel_objetivo.modulate.a = 0.0
	_panel_objetivo.visible = true
	_tween_objetivo = create_tween()
	_tween_objetivo.tween_property(_panel_objetivo, "modulate:a", 1.0, 0.4)
	_tween_objetivo.tween_interval(SEG_ATENUAR)   # ya leído: se aparta para no tapar el juego
	var en_jefe := _panel_jefe != null and _panel_jefe.visible
	_tween_objetivo.tween_property(_panel_objetivo, "modulate:a", 0.0 if en_jefe else ALFA_ATENUADO, 0.6)

func completar_objetivo() -> void:
	if not _panel_objetivo.visible:
		return
	_objetivo_completo = true
	if _tween_objetivo and _tween_objetivo.is_valid():
		_tween_objetivo.kill()
	_panel_objetivo.modulate.a = 1.0
	_marca_objetivo.texture = _tex_rombo_teal
	var t := create_tween()
	_tween_objetivo = t
	t.tween_property(_linea_tachado, "anchor_right", 1.0, 0.35)
	t.parallel().tween_property(_lbl_objetivo, "modulate", Color(0.55, 0.9, 0.85, 0.6), 0.35)
	t.tween_interval(1.1)
	t.tween_property(_panel_objetivo, "modulate:a", 0.0, 0.45)
	t.tween_callback(func():
		if _objetivo_completo:
			_panel_objetivo.visible = false)

func mostrar_indicacion(texto_pc: String, texto_movil: String, accion: String = "") -> void:
	_lbl_indicacion.text = texto_movil if _es_movil() else texto_pc
	# sobre los botones táctiles en móvil; más cerca del borde en PC
	var _bt := _nodo_botones_moviles()
	var en_jefe := _panel_jefe != null and _panel_jefe.visible
	if en_jefe:
		# encima de la barra de la jefa, sin taparla
		_panel_indicacion.anchor_top = 1.0
		_panel_indicacion.anchor_bottom = 1.0
		_panel_indicacion.grow_vertical = Control.GROW_DIRECTION_BEGIN
		var alto_jefe := _panel_jefe.get_combined_minimum_size().y
		_panel_indicacion.offset_bottom = -(MARGEN_JEFE + alto_jefe + 10.0)
		_panel_indicacion.offset_top = _panel_indicacion.offset_bottom - 44.0
	elif _es_movil() or (_bt != null and _bt.visible):
		# arriba, bajo el objetivo: los botones táctiles ocupan la parte inferior
		_panel_indicacion.anchor_top = 0.0
		_panel_indicacion.anchor_bottom = 0.0
		_panel_indicacion.grow_vertical = Control.GROW_DIRECTION_END
		var y := 12.0 + _caja_sup.get_combined_minimum_size().y + 8.0
		_panel_indicacion.offset_top = y
		_panel_indicacion.offset_bottom = y + 40.0
	else:
		_panel_indicacion.anchor_top = 1.0
		_panel_indicacion.anchor_bottom = 1.0
		_panel_indicacion.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_panel_indicacion.offset_bottom = -16.0
		_panel_indicacion.offset_top = -56.0
	_panel_indicacion.modulate.a = 0.0
	_panel_indicacion.visible = true
	if _tween_ind_alfa and _tween_ind_alfa.is_valid():
		_tween_ind_alfa.kill()
	_tween_ind_alfa = create_tween()
	_tween_ind_alfa.tween_property(_panel_indicacion, "modulate:a", 1.0, 0.3)
	_tween_ind_alfa.tween_interval(SEG_ATENUAR)
	if en_jefe:   # en combate el aviso se va del todo: la pantalla queda para esquivar
		_tween_ind_alfa.tween_property(_panel_indicacion, "modulate:a", 0.0, 0.6)
		_tween_ind_alfa.tween_callback(func() -> void: _panel_indicacion.visible = false)
	else:
		_tween_ind_alfa.tween_property(_panel_indicacion, "modulate:a", ALFA_ATENUADO, 0.6)
	_detener_pulso()
	if accion.is_empty():
		return
	var boton := _buscar_boton_tactil(accion)
	if boton:
		_boton_pulsado = boton
		_tween_indicacion = create_tween().set_loops()
		_tween_indicacion.tween_property(boton, "scale", Vector2(1.18, 1.18), 0.4)
		_tween_indicacion.tween_property(boton, "scale", Vector2.ONE, 0.4)

func ocultar_indicacion() -> void:
	_panel_indicacion.visible = false
	_detener_pulso()

func mostrar_jefe(nombre: String, vida: float, vida_max: float) -> void:
	_lbl_jefe.text = nombre.to_upper()
	_b_jefe["eco"].value = vida
	_set_barra(_b_jefe, vida, vida_max)
	_panel_jefe.visible = true
	_colocar_marcas_jefe.call_deferred()
	if _minimapa:
		_minimapa.por_jefe = true

func actualizar_jefe(v: float, m: float) -> void:
	_set_barra(_b_jefe, v, m)

func ocultar_jefe() -> void:
	_panel_jefe.visible = false
	if _minimapa:
		_minimapa.por_jefe = false

func ocultar_carga_convergencia() -> void:
	_panel_conv.visible = false
	_conv_actual = 0

func mostrar_carga_convergencia(actual: int, total: int) -> void:
	total = maxi(total, 1)
	actual = clampi(actual, 0, total)
	_lbl_convergencia.text = "LUZ DE LUMENAR  %d / %d" % [actual, total]
	if _orbes.size() != total:
		_reconstruir_orbes(total)
	for i in _orbes.size():
		var lleno := i < actual
		var halo: TextureRect = _orbes[i].get_node("Halo")
		var anillo: TextureRect = _orbes[i].get_node("Anillo")
		halo.modulate = Color(2.4, 2.0, 2.6, 1) if lleno else Color(0.224, 0.345, 0.478, 0.0)
		anillo.texture = _tex("marcos_retrato/x2/marco_retrato_circular_%s.png" % ("dorado" if lleno else "violeta"))
		if lleno and i >= _conv_actual:
			_orbes[i].pivot_offset = _orbes[i].custom_minimum_size * 0.5
			_orbes[i].scale = Vector2(1.5, 1.5)
			create_tween().tween_property(_orbes[i], "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_conv_actual = actual
	_panel_conv.visible = true

func mostrar_boton_interactuar(objetivo: Node) -> void:
	_objetivo_actual = objetivo
	if _btn_interactuar.visible:
		return
	_btn_interactuar.visible = true
	if _tween_interactuar and _tween_interactuar.is_valid():
		_tween_interactuar.kill()
	_tween_interactuar = create_tween().set_loops()
	_tween_interactuar.tween_property(_halo_interactuar, "modulate:a", 0.25, 0.7)
	_tween_interactuar.tween_property(_halo_interactuar, "modulate:a", 1.0, 0.7)

func ocultar_boton_interactuar() -> void:
	_objetivo_actual = null
	_btn_interactuar.visible = false
	if _tween_interactuar and _tween_interactuar.is_valid():
		_tween_interactuar.kill()

func _liberar_acciones_tactiles(n: Node) -> void:
	for c in n.get_children():
		if c.has_method("_release_button"):
			c.call("_release_button")
		elif c is Control and "action_name" in c and InputMap.has_action(str(c.get("action_name"))):
			Input.action_release(str(c.get("action_name")))
		_liberar_acciones_tactiles(c)
	for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		Input.action_release(a)

func modo_cine(activo: bool) -> void:
	_contenido.visible = not activo
	var botones := _nodo_botones_moviles()
	if botones and activo:
		_liberar_acciones_tactiles(botones)
	if botones:
		botones.visible = not activo
	var t := create_tween().set_parallel(true)
	var alto := 90.0 if activo else 0.0
	t.tween_property(_franja_sup, "custom_minimum_size:y", alto, 0.4)
	t.tween_property(_franja_inf, "custom_minimum_size:y", alto, 0.4)

## Oculta/muestra los botones tactiles (p. ej. durante un dialogo). Devuelve true si los oculto ahora
## (para que quien llama sepa si debe restaurarlos); no toca nada si ya estaban ocultos (modo cine).
func pausar_botones_tactiles(pausar: bool) -> bool:
	var botones := _nodo_botones_moviles()
	if botones == null:
		return false
	if pausar:
		if not botones.visible:
			return false
		_liberar_acciones_tactiles(botones)
		botones.visible = false
		return true
	botones.visible = true
	return false

func destello(color: Color, dur: float) -> void:
	_destello.color = Color(color.r, color.g, color.b, 1.0)
	_destello.modulate.a = 1.0
	_destello.visible = true
	var t := create_tween()
	t.tween_property(_destello, "modulate:a", 0.0, maxf(dur, 0.01))
	t.tween_callback(func(): _destello.visible = false)

# ----------------------------------------------------------------------------
# Callbacks
# ----------------------------------------------------------------------------
func _on_vida(v: float, m: float) -> void:
	_set_barra(_b_vida, v, m)
	_b_vida["texto"].text = "%d / %d" % [roundi(v), roundi(m)]

func _on_ingredientes(_id: String, _total: int) -> void:
	_refrescar_ingredientes()

func _refrescar_ingredientes() -> void:
	var total := 0
	for k in EstadoJuego.ingredientes:
		total += int(EstadoJuego.ingredientes[k])
	_lbl_ingredientes.text = "x %d" % total

func _on_habilidades(permitidas: Array[String]) -> void:
	var raiz := _nodo_botones_moviles()
	if raiz == null:
		return
	_ocultar_bloqueados(raiz, permitidas)

func _ocultar_bloqueados(n: Node, permitidas: Array[String]) -> void:
	for c in n.get_children():
		if c is Control and "action_name" in c:
			var a: String = c.get("action_name")
			# salto y movimiento siempre visibles; solo se filtran habilidades
			if a in ["ataque_basico", "dash", "habilidad_1", "habilidad_definitiva"]:
				c.visible = permitidas.is_empty() or permitidas.has(a)
		_ocultar_bloqueados(c, permitidas)

func _on_interactuar_pulsado() -> void:
	if is_instance_valid(_objetivo_actual) and _objetivo_actual.has_method("interactuar"):
		_objetivo_actual.interactuar()

# ----------------------------------------------------------------------------
# Utilidades
# ----------------------------------------------------------------------------
func _es_movil() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func _nodo_botones_moviles() -> Node:
	var esc := get_tree().current_scene
	if esc == null:
		return null
	return esc.find_child("SistemaBotonesMobiles", true, false)

func _buscar_boton_tactil(accion: String) -> Control:
	var raiz := _nodo_botones_moviles()
	if raiz == null:
		return null
	return _buscar_accion(raiz, accion)

func _buscar_accion(n: Node, accion: String) -> Control:
	for c in n.get_children():
		if c is Control and "action_name" in c and c.get("action_name") == accion:
			return c
		var r := _buscar_accion(c, accion)
		if r:
			return r
	return null

func _detener_pulso() -> void:
	if _tween_indicacion and _tween_indicacion.is_valid():
		_tween_indicacion.kill()
	if is_instance_valid(_boton_pulsado):
		_boton_pulsado.scale = Vector2.ONE
	_boton_pulsado = null

# ----------------------------------------------------------------------------
# Construcción de la interfaz
# ----------------------------------------------------------------------------
func _tex(ruta: String) -> Texture2D:
	return load(UI + ruta) as Texture2D

## Panel del pack (9-slice del tema). variacion: "", "CajaDorada", "CajaTooltip", "CajaCinta"...
func _panel(variacion := "", alfa := ALFA_PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	if variacion != "":
		p.theme_type_variation = variacion
	p.self_modulate = Color(1, 1, 1, alfa)   # solo el fondo; los hijos y los tweens de modulate no se ven afectados
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _label(texto := "", tam := 18, color := COLOR_TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", tam)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _ignorar(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _icono(ruta: String, lado := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(ruta)
	t.stretch_mode = TextureRect.STRETCH_KEEP
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lado > 0.0:
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(lado, lado)
		t.stretch_mode = TextureRect.STRETCH_SCALE
	return t

func _nine(ruta: String, margen: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = _tex(ruta)
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.patch_margin_left = margen
	n.patch_margin_top = margen
	n.patch_margin_right = margen
	n.patch_margin_bottom = margen
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n

## Barra del pack: marco 9-slice + "eco" de daño (oro) que se vacía despacio + relleno + texto opcional.
## tipo: "vida", "mana", "jefe", "oro" (archivo barra_relleno_<tipo>.png).
func _crear_barra(tipo: String, tam: Vector2) -> Dictionary:
	var marco := Control.new()
	marco.custom_minimum_size = tam
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(_nine("barras/x2/barra_marco.png", 16))
	(marco.get_child(0) as NinePatchRect).patch_margin_top = 8
	(marco.get_child(0) as NinePatchRect).patch_margin_bottom = 8
	var eco := TextureProgressBar.new()
	var fill := TextureProgressBar.new()
	var rel := ["barra_relleno_oro.png", "barra_relleno_%s.png" % tipo]
	var bs := [eco, fill]
	for k in 2:
		var b: TextureProgressBar = bs[k]
		b.texture_progress = _tex("barras/x2/" + rel[k])
		b.nine_patch_stretch = true
		b.stretch_margin_left = 10
		b.stretch_margin_right = 10
		b.stretch_margin_top = 4
		b.stretch_margin_bottom = 4
		b.step = 0.01
		b.max_value = 1.0
		b.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.offset_left = 4
		b.offset_right = -4
		b.offset_top = 6
		b.offset_bottom = -6
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marco.add_child(b)
	eco.modulate = Color(1, 1, 1, 0.85)
	var txt := _label("", 14)
	txt.set_anchors_preset(Control.PRESET_FULL_RECT)
	txt.offset_top = -2
	txt.offset_bottom = -2
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	txt.add_theme_color_override("font_outline_color", Color(0.047, 0.098, 0.153, 1))
	txt.add_theme_constant_override("outline_size", 4)
	marco.add_child(txt)
	return {"marco": marco, "fill": fill, "eco": eco, "texto": txt, "tween": null}

func _set_barra(b: Dictionary, v: float, m: float) -> void:
	var fill: Range = b["fill"]
	var eco: Range = b["eco"]
	var m2 := maxf(m, 1.0)
	fill.max_value = m2
	eco.max_value = m2
	var antes := fill.value
	fill.value = v
	var tw = b["tween"]
	if tw and tw.is_valid():
		tw.kill()
	if v >= eco.value or not visible:
		eco.value = v
		return
	if v < antes:
		fill.modulate = Color(2.2, 2.2, 2.2)
	var t := create_tween()
	b["tween"] = t
	t.tween_property(fill, "modulate", Color.WHITE, 0.15)
	t.tween_interval(0.25)
	t.tween_property(eco, "value", v, 0.4)

func _reconstruir_orbes(total: int) -> void:
	for o in _orbes:
		o.queue_free()
	_orbes.clear()
	_conv_actual = 0
	for i in total:
		var o := Control.new()
		o.custom_minimum_size = Vector2(64, 64)
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var anillo := _icono("marcos_retrato/x2/marco_retrato_circular_violeta.png")
		anillo.name = "Anillo"
		anillo.set_anchors_preset(Control.PRESET_FULL_RECT)
		o.add_child(anillo)
		var halo := TextureRect.new()
		halo.name = "Halo"
		halo.texture = load(HALO_VIOLETA)
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.stretch_mode = TextureRect.STRETCH_SCALE
		halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		halo.set_anchors_preset(Control.PRESET_FULL_RECT)
		halo.offset_left = -6
		halo.offset_top = -6
		halo.offset_right = 6
		halo.offset_bottom = 6
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.add_child(halo)
		_fila_orbes.add_child(o)
		_orbes.append(o)

func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_raiz.theme = load(TEMA)
	add_child(_raiz)

	_contenido = Control.new()
	_contenido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_contenido)
	ZonaSegura.vincular(_contenido)   # notch / esquinas redondeadas

	_tex_rombo_dorado = _tex("decoracion/x2/rombo_dorado.png")
	_tex_rombo_teal = _tex("decoracion/x2/rombo_teal.png")
	_construir_jugador()
	_construir_zona_superior()
	_construir_mapa()
	_construir_indicacion()
	_construir_barra_jefe()
	_construir_interactuar()

	# Franjas de cine en su propia capa (9): por debajo de los dialogos (10), para no recortar la caja de texto
	var capa_cine := CanvasLayer.new()
	capa_cine.layer = 9
	add_child(capa_cine)
	_franja_sup = ColorRect.new()
	_franja_sup.color = Color.BLACK
	_franja_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_franja_sup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_cine.add_child(_franja_sup)
	_franja_inf = ColorRect.new()
	_franja_inf.color = Color.BLACK
	_franja_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_franja_inf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_franja_inf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_cine.add_child(_franja_inf)

	# Destello a pantalla completa
	_destello = ColorRect.new()
	_destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destello.visible = false
	_raiz.add_child(_destello)

func _construir_jugador() -> void:
	var panel := _panel()
	panel.position = Vector2(14, 10)
	_contenido.add_child(panel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fila)

	# Retrato (reescalado al hueco) con marco dorado del pack
	var lado := 56.0
	var cuadro := Control.new()
	cuadro.custom_minimum_size = Vector2(lado, lado)
	cuadro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cuadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(cuadro)
	var fondo := Panel.new()
	fondo.theme_type_variation = &"PanelInterior"
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cuadro.add_child(fondo)
	var retrato := TextureRect.new()
	if ResourceLoader.exists(RETRATO):
		retrato.texture = load(RETRATO)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # arte HD reducido: sin nearest
	retrato.set_anchors_preset(Control.PRESET_FULL_RECT)
	retrato.offset_left = 5
	retrato.offset_top = 5
	retrato.offset_right = -5
	retrato.offset_bottom = -5
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cuadro.add_child(retrato)
	cuadro.add_child(_nine("marcos_retrato/x2/marco_retrato_dorado.png", 12))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(col)
	col.add_child(_label("VESPERA", 13, COLOR_DORADO))
	_b_vida = _crear_barra("vida", Vector2(140, 24))
	col.add_child(_b_vida["marco"])

	var ing := HBoxContainer.new()
	ing.add_theme_constant_override("separation", 8)
	ing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ing)
	ing.add_child(_icono("iconos/x2/icono_gema.png"))
	_lbl_ingredientes = _label("x 0", 15, COLOR_TEAL)
	_lbl_ingredientes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ing.add_child(_lbl_ingredientes)

func _construir_zona_superior() -> void:
	var caja := VBoxContainer.new()
	_caja_sup = caja
	caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	caja.offset_top = 8
	caja.add_theme_constant_override("separation", 4)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenido.add_child(caja)

	# Objetivo: cinta con el título + panel dorado
	var vobj := VBoxContainer.new()
	vobj.add_theme_constant_override("separation", -4)
	vobj.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vobj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vobj.visible = false
	caja.add_child(vobj)
	_panel_objetivo = vobj
	var cinta := _panel("CajaCinta", 1.0)
	cinta.custom_minimum_size = Vector2(0, 40)
	cinta.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tc := _label("OBJETIVO", 15, COLOR_DORADO)
	tc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cinta.add_child(tc)
	cinta.visible = false   # la cinta «OBJETIVO» ocupaba 40 px: el rombo dorado ya lo indica
	vobj.add_child(cinta)
	var po := _panel("CajaDorada")
	po.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vobj.add_child(po)
	var fo := HBoxContainer.new()
	fo.add_theme_constant_override("separation", 10)
	fo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	po.add_child(fo)
	_marca_objetivo = _icono("decoracion/x2/rombo_dorado.png")
	_marca_objetivo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fo.add_child(_marca_objetivo)
	_lbl_objetivo = _label("", 16)
	_lbl_objetivo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fo.add_child(_lbl_objetivo)
	_linea_tachado = ColorRect.new()
	_linea_tachado.color = COLOR_TEAL
	_linea_tachado.anchor_left = 0.0
	_linea_tachado.anchor_right = 0.0
	_linea_tachado.anchor_top = 0.55
	_linea_tachado.anchor_bottom = 0.55
	_linea_tachado.offset_top = -1
	_linea_tachado.offset_bottom = 1
	_linea_tachado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_objetivo.add_child(_linea_tachado)

	# Convergencia (4 orbes en fila con el título)
	_panel_conv = _panel()
	_panel_conv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel_conv.visible = false
	caja.add_child(_panel_conv)
	var hc := HBoxContainer.new()
	hc.add_theme_constant_override("separation", 18)
	hc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_conv.add_child(hc)
	_lbl_convergencia = _label("LUZ DE LUMENAR", 18, Color(0.678, 0.816, 0.973))
	_lbl_convergencia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hc.add_child(_lbl_convergencia)
	_fila_orbes = HBoxContainer.new()
	_fila_orbes.add_theme_constant_override("separation", 8)
	_fila_orbes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hc.add_child(_fila_orbes)

## Minimapa arriba a la derecha + botón «Mapa» debajo (dentro de _contenido: zona segura y modo cine) y pantalla de mapa aparte.
func _construir_mapa() -> void:
	var dx := 14.0 + (80.0 if _es_movil() else 0.0)   # en móvil, a la izquierda del botón de pausa
	_minimapa = Minimapa.new()
	_minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimapa.offset_left = -(dx + Minimapa.TAM.x)
	_minimapa.offset_right = -dx
	_minimapa.offset_top = 14
	_minimapa.offset_bottom = 14 + Minimapa.TAM.y
	_contenido.add_child(_minimapa)
	_btn_mapa = Button.new()
	_btn_mapa.text = "Mapa"
	_btn_mapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_mapa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_btn_mapa.clip_text = true
	_btn_mapa.offset_left = -(dx + 56.0)
	_btn_mapa.offset_right = -dx
	_btn_mapa.offset_top = 14 + Minimapa.TAM.y + 8
	_btn_mapa.offset_bottom = 14 + Minimapa.TAM.y + 8 + 56
	_btn_mapa.custom_minimum_size = Vector2(56, 56)
	_btn_mapa.focus_mode = Control.FOCUS_NONE
	_btn_mapa.add_theme_font_size_override("font_size", 15)
	_contenido.add_child(_btn_mapa)
	_minimapa.boton = _btn_mapa
	_pantalla_mapa = PantallaMapa.new()
	_raiz.add_child(_pantalla_mapa)
	_btn_mapa.pressed.connect(_pantalla_mapa.abrir)
	_minimapa.pulsado.connect(_pantalla_mapa.abrir)

func _construir_indicacion() -> void:
	# Fila de ancho completo anclada abajo; el panel se centra dentro.
	var fila := HBoxContainer.new()
	fila.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fila.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.visible = false
	_contenido.add_child(fila)
	_panel_indicacion = fila
	var panel := MarginContainer.new()
	for lado in ["left", "right"]:
		panel.add_theme_constant_override("margin_" + lado, 26)
	for lado in ["top", "bottom"]:
		panel.add_theme_constant_override("margin_" + lado, 9)
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(panel)
	_marco_aviso(panel)
	_lbl_indicacion = _label("", 15)
	_lbl_indicacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_indicacion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_child(_lbl_indicacion)

## Barra de la jefa abajo en el centro (estilo metroidvania): nombre con gemas, marco PixelLab 9-slice
## (alas y rosetones), relleno violeta con eco de daño y marcas de los tres corazones.
func _construir_barra_jefe() -> void:
	var vj := VBoxContainer.new()
	vj.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	vj.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vj.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vj.offset_bottom = -MARGEN_JEFE
	vj.add_theme_constant_override("separation", -6)
	vj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vj.visible = false
	_contenido.add_child(vj)
	_panel_jefe = vj
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vj.add_child(fila)
	fila.add_child(_icono("jefe/aviso_gema.png"))
	_lbl_jefe = _label("", 18, Color("#E6DCFF"))
	_lbl_jefe.add_theme_color_override("font_outline_color", Color("#0B0818"))
	_lbl_jefe.add_theme_constant_override("outline_size", 6)
	fila.add_child(_lbl_jefe)
	fila.add_child(_icono("jefe/aviso_gema.png"))
	for g in [fila.get_child(0), fila.get_child(2)]:
		(g as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var marco := Control.new()
	marco.custom_minimum_size = Vector2(ANCHO_JEFE, 62)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vj.add_child(marco)
	var eco := TextureProgressBar.new()
	var fill := TextureProgressBar.new()
	for par in [[eco, "barra_jefe_eco.png"], [fill, "barra_jefe_relleno.png"]]:
		var b: TextureProgressBar = par[0]
		b.texture_progress = load(UI_JEFE + par[1])
		b.nine_patch_stretch = true
		b.step = 0.01
		b.max_value = 1.0
		b.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.offset_left = 80
		b.offset_right = -80
		b.offset_top = 18
		b.offset_bottom = -20
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marco.add_child(b)
	for k in [1, 2]:   # marcas de los tres corazones
		var m := ColorRect.new()
		m.color = Color("#0B0818")
		m.anchor_left = 0.0
		m.anchor_right = 0.0
		m.offset_top = 18
		m.offset_bottom = 42
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.set_meta("k", k)
		marco.add_child(m)
	var n := NinePatchRect.new()
	n.texture = load(UI_JEFE + "barra_jefe_marco.png")
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.patch_margin_left = 84
	n.patch_margin_right = 86
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(n)
	marco.resized.connect(_colocar_marcas_jefe)
	var txt := Label.new()   # _set_barra espera un texto; la barra de la jefa no muestra números
	txt.visible = false
	marco.add_child(txt)
	_b_jefe = {"marco": marco, "fill": fill, "eco": eco, "texto": txt, "tween": null}

## Marcas de los tres corazones sobre el relleno (a 1/3 y 2/3 del hueco de la barra).
func _colocar_marcas_jefe() -> void:
	var marco: Control = _b_jefe["marco"]
	var ancho := marco.size.x - 160.0
	for c in marco.get_children():
		if c.has_meta("k"):
			var x := 80.0 + roundf(ancho * float(c.get_meta("k")) / 3.0)
			(c as ColorRect).offset_left = x - 1.0
			(c as ColorRect).offset_right = x + 1.0

## Marco de aviso (PixelLab) dibujado sobre el propio contenedor `c`, detrás de sus hijos:
## fondo oscuro translúcido con esquinas de plata y una gema a cada lado.
func _marco_aviso(c: Control) -> void:
	var esq: Texture2D = load(UI_JEFE + "aviso_esquina.png")
	var gema: Texture2D = load(UI_JEFE + "aviso_gema.png")
	c.draw.connect(func() -> void:
		var s := c.size
		c.draw_rect(Rect2(Vector2(2, 2), s - Vector2(4, 4)), Color(0.043, 0.031, 0.094, 0.82))
		var e := esq.get_size()
		c.draw_texture_rect(esq, Rect2(Vector2.ZERO, e), false)
		c.draw_texture_rect(esq, Rect2(Vector2(s.x, 0), Vector2(-e.x, e.y)), false)
		c.draw_texture_rect(esq, Rect2(Vector2(0, s.y), Vector2(e.x, -e.y)), false)
		c.draw_texture_rect(esq, Rect2(s, -e), false)
		var g := gema.get_size()
		c.draw_texture(gema, Vector2(-g.x * 0.5, (s.y - g.y) * 0.5).floor())
		c.draw_texture(gema, Vector2(s.x - g.x * 0.5, (s.y - g.y) * 0.5).floor()))
	c.resized.connect(c.queue_redraw)

func _construir_interactuar() -> void:
	# Botón redondo del pack (x3 = 96 px, objetivo táctil cómodo) con halo dorado, sobre los botones de acción.
	var lado := 96.0
	_btn_interactuar = Button.new()
	_btn_interactuar.theme_type_variation = &"BotonRedondo"
	_btn_interactuar.text = "USAR"
	_btn_interactuar.custom_minimum_size = Vector2(lado, lado)
	_btn_interactuar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_interactuar.offset_left = -(lado + 34)
	_btn_interactuar.offset_right = -34
	_btn_interactuar.offset_top = -(lado + 330)   # por encima de la columna de botones de accion (techo en -315)
	_btn_interactuar.offset_bottom = -330
	_btn_interactuar.focus_mode = Control.FOCUS_NONE
	_btn_interactuar.add_theme_font_size_override("font_size", 20)
	_btn_interactuar.pressed.connect(_on_interactuar_pulsado)
	_btn_interactuar.visible = false
	_contenido.add_child(_btn_interactuar)
	_halo_interactuar = TextureRect.new()
	_halo_interactuar.texture = load(HALO_DORADO)
	_halo_interactuar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_halo_interactuar.stretch_mode = TextureRect.STRETCH_SCALE
	_halo_interactuar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_halo_interactuar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_halo_interactuar.offset_left = -26
	_halo_interactuar.offset_top = -26
	_halo_interactuar.offset_right = 26
	_halo_interactuar.offset_bottom = 26
	_halo_interactuar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo_interactuar.show_behind_parent = true
	_btn_interactuar.add_child(_halo_interactuar)
