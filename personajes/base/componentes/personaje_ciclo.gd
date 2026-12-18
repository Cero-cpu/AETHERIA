class_name PersonajeCiclo
extends RefCounted
## Orquesta el _physics_process del PersonajeBase en pasos pequeños.

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func procesar(delta: float) -> void:
	if p.levitando and not p.is_dead:
		p.levitacion.procesar(delta)
		return
	if p.is_dead:
		p.estados.procesar_muerto(delta)
		return
	if p.global_position.y > p.limite_caida_y:
		p.vida_actual = 0.0
		p.vida_cambiada.emit(0.0, p.vida_maxima)
		p.morir()
		return
	if p.is_hit:
		p._hit_timer -= delta
		if p._hit_timer <= 0.0:
			p.is_hit = false
	if DialogueManager.is_active or p.entrada_bloqueada:
		p.estados.procesar_bloqueado(delta)
		return
	var direction := Input.get_axis("ui_left", "ui_right")
	p.entrada.cancelar_taunt_por_input(direction)
	for comp in p.componentes_mecanicas:
		comp.procesar_mecanica(delta)
	if p.is_dashing:
		_dash_en_curso(delta)
		return
	p.entrada.procesar_acciones(delta)
	_locomocion(delta, direction)
	p.taunt.procesar_inactividad(delta, direction)
	p.update_animations(direction)
	p.fisica.corregir_esquina(delta)
	p.move_and_slide()


## Movimiento exclusivo de un dash en curso: solo se recuerdan las pulsaciones.
func _dash_en_curso(delta: float) -> void:
	if not p.is_on_floor():
		p.coyote_timer = 0.0
	if p.movimiento.pulso_salto():
		p.jump_buffer_timer = p.jump_buffer_time
	p.entrada.registrar_buffer(delta)
	p.move_and_slide()


func _locomocion(delta: float, direction: float) -> void:
	var m := p.movimiento
	m.suelo_y_coyote(delta)
	m.buffer_salto(delta)
	m.gravedad(delta)
	m.salto()
	m.salto_variable()
	m.horizontal(delta, direction)
