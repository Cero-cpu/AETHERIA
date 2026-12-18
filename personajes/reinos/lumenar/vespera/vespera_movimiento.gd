class_name VesperaMovimiento
extends RefCounted
## Sensación de control: cancelaciones, inercia del dash, giros y caída rápida.

var v: Vespera
var inercia := 0.0
var estaba_dash := false


func _init(dueno: Vespera) -> void:
	v = dueno


func _dash() -> MecanicaDashVespera:
	return v._buscar_componente_por_tipo(MecanicaDashVespera) as MecanicaDashVespera


func _ataque() -> MecanicaAtaqueVespera:
	return v._buscar_componente_por_tipo(MecanicaAtaqueVespera) as MecanicaAtaqueVespera


## El dash corta la recuperación del ataque y el salto corta el dash.
func gestionar_cancelaciones() -> void:
	var ataque := _ataque()
	var dash := _dash()
	if ataque and ataque.puede_cancelarse_con_dash() and dash and dash.enabled:
		var quiere_dash: bool = v.is_action_just_pressed_safe("dash") or float(v._buffer_acciones.get("dash", 0.0)) > 0.0
		if quiere_dash:
			ataque.cancelar_por_dash()
	if dash and dash.is_dashing and dash.tiempo_en_dash() >= v.dash_salto_tras:
		var quiere_salto: bool = v.is_action_just_pressed_safe("salto") or v.is_action_just_pressed_safe("ui_accept")
		if quiere_salto and (v.is_on_floor() or v.coyote_timer > 0.0 or v.jumps_left > 0):
			dash.finalizar_dash()
			inercia = v.inercia_salto_dash_t


## Mantiene la velocidad del dash un instante al terminar (suaviza el frenazo).
func actualizar_inercia(delta: float) -> void:
	var dash := _dash()
	var dashing: bool = dash != null and dash.is_dashing
	if estaba_dash and not dashing and inercia <= 0.0:
		inercia = v.inercia_dash_t
	estaba_dash = dashing
	inercia = maxf(inercia - delta, 0.0)


func aceleracion() -> float:
	var a := aceleracion_con_giro()
	if inercia > 0.0 and absf(v.velocity.x) > v.max_speed * 1.05:
		var dir := Input.get_axis("ui_left", "ui_right")
		if is_zero_approx(dir) or signf(dir) == signf(v.velocity.x):
			a *= 0.2   # sigue deslizando con lo que traía
	return a


## Giro: si la entrada va contra la velocidad en el suelo, frena y arranca antes.
func aceleracion_con_giro() -> float:
	var a := v.get_acceleration_base()
	var dir := Input.get_axis("ui_left", "ui_right")
	if v.is_on_floor() and not is_zero_approx(dir) and absf(v.velocity.x) > 10.0 and signf(dir) != signf(v.velocity.x):
		a *= v.giro_multiplicador
	return a


func velocidad_maxima() -> float:
	var ataque := _ataque()
	if ataque and ataque.is_attacking:
		return v.max_speed * (v.velocidad_lanzando if v.is_on_floor() else 0.9)
	return v.max_speed


func cayendo_rapido() -> bool:
	return not v.is_on_floor() and v.velocity.y > 0.0 and not v.is_action_busy() and Input.is_action_pressed("ui_down")
