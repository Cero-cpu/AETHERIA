class_name AtajosTeclado
extends RefCounted
## Registra en el InputMap los atajos de teclado/ratón si faltan.
## No pisa acciones ya definidas (por ejemplo las añadidas por los botones táctiles
## sin eventos): solo añade los eventos que falten.

static func registrar() -> void:
	_asegurar("ui_left", [_tecla(KEY_A)])
	_asegurar("ui_right", [_tecla(KEY_D)])
	_asegurar("salto", [_tecla(KEY_SPACE), _tecla(KEY_W)])
	_asegurar("ataque_basico", [_tecla(KEY_J)])
	_asegurar("dash", [_tecla(KEY_K), _tecla(KEY_SHIFT)])
	_asegurar("habilidad_1", [_tecla(KEY_L)])
	_asegurar("habilidad_definitiva", [_tecla(KEY_I)])
	_asegurar("interactuar", [_tecla(KEY_E)])
	_asegurar("mapa", [_tecla(KEY_M), _tecla(KEY_TAB)])

static func _asegurar(accion: String, eventos: Array) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion)
	for ev in eventos:
		if not InputMap.action_has_event(accion, ev):
			InputMap.action_add_event(accion, ev)

static func _tecla(k: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	return ev

static func _raton(b: MouseButton) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = b
	return ev
