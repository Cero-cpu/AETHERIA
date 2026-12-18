class_name HudMapa
extends HudModulo
## Minimapa redondo arriba a la derecha, fila de botones redondos a su izquierda y la pantalla del mapa.

var minimapa: Minimapa
var menus: MenusSuperiores
var pantalla: PantallaMapa


## Dentro de _contenido: zona segura y modo cine.
func construir() -> void:
	var marco := MarcoMinimapa.new()
	marco.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	marco.offset_left = -(14.0 + Minimapa.TAM.x)
	marco.offset_right = -14.0
	marco.offset_top = 10
	marco.offset_bottom = 10 + Minimapa.TAM.y
	h._contenido.add_child(marco)
	minimapa = marco.minimapa
	menus = MenusSuperiores.new()
	menus.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menus.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menus.offset_right = -(14.0 + Minimapa.TAM.x + 10.0)
	menus.offset_top = 10
	h._contenido.add_child(menus)
	minimapa.boton = menus
	pantalla = PantallaMapa.new()
	h._raiz.add_child(pantalla)
	menus.mapa.connect(pantalla.abrir)
	menus.ajustes.connect(Pausa.abrir)
	menus.proximamente.connect(h.jug.aviso.mostrar)
	minimapa.pulsado.connect(pantalla.abrir)
	Pausa.boton_propio = false
