class_name HudJugador
extends HudModulo
## Bloque del jugador: retrato con vida y gemas, columna de equipo y aviso «Próximamente».

var retrato: RetratoJugador
var columna: ColumnaEquipo
var aviso: AvisoHud


func construir() -> void:
	retrato = RetratoJugador.new()
	retrato.position = Vector2(14, 8)
	h._contenido.add_child(retrato)
	columna = ColumnaEquipo.new()
	columna.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	columna.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	columna.offset_right = -14.0
	columna.offset_top = -160.0   # algo por encima del centro: no choca con el arco de botones
	h._contenido.add_child(columna)
	aviso = AvisoHud.new()
	aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aviso.offset_top = 96.0
	h._contenido.add_child(aviso)
	columna.bloqueada_pulsada.connect(aviso.mostrar.bind("Próximamente"))


func activar(p: PersonajeBase) -> void:
	if p:
		if not p.vida_cambiada.is_connected(on_vida):
			p.vida_cambiada.connect(on_vida)
		on_vida(p.vida_actual, p.vida_maxima)


func desactivar(p) -> void:
	if is_instance_valid(p) and p.vida_cambiada.is_connected(on_vida):
		p.vida_cambiada.disconnect(on_vida)


func on_vida(v: float, m: float) -> void:
	retrato.poner_vida(v, m)
	columna.poner_vida(v, m)


func on_ingredientes(_id: String, _total: int) -> void:
	refrescar_ingredientes()


func refrescar_ingredientes() -> void:
	var total := 0
	for k in EstadoJuego.ingredientes:
		total += int(EstadoJuego.ingredientes[k])
	retrato.poner_gemas(total)
