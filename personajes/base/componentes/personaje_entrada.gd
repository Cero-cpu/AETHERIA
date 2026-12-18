class_name PersonajeEntrada
extends RefCounted
## Entrada segura y buffer de acciones (ataque/dash/habilidades) del PersonajeBase.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func just_pressed_safe(action: String) -> bool:
	if Engine.get_physics_frames() - p._frame_bloqueo <= 2:
		return false
	if action.is_empty() or not InputMap.has_action(action):
		return false
	return Input.is_action_just_pressed(action)


func just_released_safe(action: String) -> bool:
	if action.is_empty() or not InputMap.has_action(action):
		return false
	return Input.is_action_just_released(action)


## Clic izquierdo REAL de ratón que la UI no consumió = ataque básico (el toque emulado se ignora).
func manejar_evento(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		p._clic_ataque = true


## Cancela el taunt ante cualquier dirección o acción.
func cancelar_taunt_por_input(direction: float) -> void:
	if not p.is_taunting:
		return
	var skill := just_pressed_safe("habilidad_1") or just_pressed_safe("definitiva") or just_pressed_safe("habilidad_2")
	var salto := just_pressed_safe("salto") or just_pressed_safe("ui_accept")
	if not is_zero_approx(direction) or salto or just_pressed_safe("ataque_basico") or just_pressed_safe("dash") or skill:
		p.cancelar_taunt()


## Registra pulsaciones mientras el personaje no puede procesarlas (p. ej. en pleno dash).
func registrar_buffer(delta: float) -> void:
	for comp in p.componentes_mecanicas:
		var nombre: String = comp.action_name
		if nombre.is_empty():
			continue
		if just_pressed_safe(nombre) or (p._clic_ataque and nombre == "ataque_basico"):
			p._buffer_acciones[nombre] = p.accion_buffer_time
		elif p._buffer_acciones.get(nombre, 0.0) > 0.0:
			p._buffer_acciones[nombre] -= delta
	p._clic_ataque = false


## Una pulsación se recuerda `accion_buffer_time` s y se ejecuta en cuanto el personaje queda libre.
func procesar_acciones(delta: float) -> void:
	for comp in p.componentes_mecanicas:
		var nombre: String = comp.action_name
		if nombre.is_empty():
			continue
		var t: float = p._buffer_acciones.get(nombre, 0.0)
		var fresca := just_pressed_safe(nombre) or (p._clic_ataque and nombre == "ataque_basico")
		if fresca:
			t = p.accion_buffer_time
		elif t > 0.0:
			t -= delta
		if t <= 0.0 or (not p.acciones_permitidas.is_empty() and not p.acciones_permitidas.has(nombre)):
			p._buffer_acciones[nombre] = 0.0
			continue
		# Pulsación nueva: se notifica siempre (el ataque ya encadena su combo); recordada: solo cuando está libre.
		if fresca or not p.is_action_busy():
			if p.is_taunting:
				p.cancelar_taunt()
			comp.ejecutar_mecanica()
			if comp.esta_activa():
				t = 0.0
		p._buffer_acciones[nombre] = t
	p._clic_ataque = false
	_definitiva_alterna()


## Acción alternativa de la definitiva ("definitiva" / "habilidad_2").
func _definitiva_alterna() -> void:
	if p.is_action_busy():
		return
	if (just_pressed_safe("definitiva") or just_pressed_safe("habilidad_2")) \
			and (p.acciones_permitidas.is_empty() or p.acciones_permitidas.has("habilidad_definitiva")):
		if p.is_taunting:
			p.cancelar_taunt()
		p.start_ultimate()
