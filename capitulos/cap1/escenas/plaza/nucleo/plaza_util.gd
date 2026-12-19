class_name PlazaUtil
extends PlazaModulo
## Utilidades de la plaza: cámara del jugador y fundido a negro propio.


## Capa propia con el velo negro (fundidos del epílogo).
func crear_velo() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 60
	d.velo = ColorRect.new()
	d.velo.color = Color(0, 0, 0, 0)
	d.velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(d.velo)
	d.add_child(capa)


func camara() -> Camera2D:
	if d.jugador == null:
		return null
	return d.jugador.find_child("Camera2D", true, false) as Camera2D


func fundido(alfa: float, dur: float) -> void:
	var t := d.create_tween()
	t.tween_property(d.velo, "color:a", alfa, dur)
	await t.finished
