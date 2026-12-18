class_name HudConstruccion
extends HudModulo
## Construye la interfaz completa del HUD: raíz, contenido (zona segura) y cada bloque por módulo.

const ZonaSegura := preload("res://sistemas/ui_tema/zona_segura.gd")


func construir() -> void:
	h._raiz = Control.new()
	h._raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	h._raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h._raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h._raiz.theme = load(HudUtil.TEMA)
	h.add_child(h._raiz)
	h._contenido = Control.new()
	h._contenido.set_anchors_preset(Control.PRESET_FULL_RECT)
	h._contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h._raiz.add_child(h._contenido)
	ZonaSegura.vincular(h._contenido)   # notch / esquinas redondeadas
	h.jug.construir()
	h.obj.construir()
	h.mapa.construir()
	h.ind.construir()
	h.jefe.construir()
	h.inter.construir()
	h.cine.construir()
