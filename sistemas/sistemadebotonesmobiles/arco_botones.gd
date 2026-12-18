class_name ArcoBotones
extends RefCounted
## Coloca los botones de accion en arco (ataque grande en la esquina) y les da cara circular dorada.
## Offsets en px desde el centro del ataque; [centro, radio, glifo].

const CENTRO_ATAQUE := Vector2(-58, -58)
const CONFIG := {
	"ataque_basico": [Vector2(0, 0), 58.0, "ataque"],
	"habilidad_1": [Vector2(-112, 6), 38.0, "habilidad"],
	"habilidad_definitiva": [Vector2(-100, -100), 40.0, "definitiva"],
	"salto": [Vector2(0, -124), 32.0, "salto"],
	"dash": [Vector2(-176, -60), 28.0, "dash"],
}

static func organizar(sistema: Node) -> void:
	var cont := sistema.get_node_or_null("Control/RightContainer") as Control
	if cont == null:
		return
	cont.offset_left = -300.0
	cont.offset_top = -260.0
	cont.offset_right = -20.0
	cont.offset_bottom = -20.0
	for b in cont.get_children():
		var acc := str(b.get("action_name")) if b is Control else ""
		if not CONFIG.has(acc) or b.has_node("Anillo"):
			continue
		var d: Array = CONFIG[acc]
		var c: Vector2 = CENTRO_ATAQUE + d[0]
		var r: float = d[1]
		b.offset_left = c.x - r
		b.offset_right = c.x + r
		b.offset_top = c.y - r
		b.offset_bottom = c.y + r
		for h in b.get_children():
			(h as CanvasItem).visible = false   # panel y texto antiguos: la cara nueva los reemplaza
		b.add_child(AnilloAccion.new(acc, d[2], _tecla(acc)))
	_tenir_joystick(sistema)

## Letra de la tecla en PC (en movil no hay indicador).
static func _tecla(accion: String) -> String:
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or not InputMap.has_action(accion):
		return ""
	for ev in InputMap.action_get_events(accion):
		if ev is InputEventKey:
			return OS.get_keycode_string(ev.get_physical_keycode_with_modifiers()).left(3)
	return ""

static func _tenir_joystick(sistema: Node) -> void:
	for par in [["Base", "joystick_base"], ["Knob", "joystick_pomo"]]:
		var p := sistema.get_node_or_null("Control/LeftContainer/VirtualJoystick/" + par[0]) as Panel
		if p == null:
			continue
		var sb := StyleBoxTexture.new()   # sprite PixelLab en lugar del StyleBoxFlat blanco
		sb.texture = HudArte.tex(par[1])
		p.add_theme_stylebox_override("panel", sb)
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
