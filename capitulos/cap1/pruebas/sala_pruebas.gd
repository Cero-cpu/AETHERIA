extends Node2D
## Sala de pruebas blanca: mide en vivo el movimiento del personaje (velocidad, salto, dash).
## Teclas: R = reiniciar posición · T = cámara lenta (x0.25) · G = cuadrícula · M = borrar récords.
## Abrir: godot --path . res://capitulos/cap1/pruebas/sala_pruebas.tscn

const CELDA := 16
const ANCHO := 2400          # largo de la sala (px), de -ANCHO/2 a ANCHO/2
const ALTO := 400            # altura útil de la sala (px)
const GRIS := Color(0.80, 0.80, 0.84)
const GRIS_FUERTE := Color(0.55, 0.55, 0.62)
const TINTA := Color(0.10, 0.10, 0.16)
## Plataformas de referencia: [x_centro, altura sobre el suelo, ancho]
const PLATAFORMAS := [[-300, 16, 96], [-150, 32, 96], [0, 48, 96], [150, 64, 96], [300, 80, 96], [450, 96, 96], [600, 112, 96], [750, 128, 96]]

@onready var _jugador: Node2D = $Personaje/Vespera
@onready var _panel: Label = $Interfaz/Panel/Texto
@onready var _rejilla: Node2D = $Rejilla

var _base_y := 0.0   # y del personaje cuando está apoyado en el suelo

# --- medición de salto ---
var _en_aire := false
var _y_inicio := 0.0
var _x_inicio := 0.0
var _t_aire := 0.0
var _y_min := 0.0
var _salto_alt := 0.0
var _salto_tiempo := 0.0
var _salto_dist := 0.0
var _rec_alt := 0.0
var _rec_dist := 0.0
var _saltos_vistos := 0
var _saltos_prev := 0
# --- medición de dash ---
var _dash_prev := false
var _dash_x0 := 0.0
var _dash_t := 0.0
var _dash_pico := 0.0
var _dash_dist := 0.0
var _dash_dur := 0.0
var _dash_vel := 0.0
# --- carrera ---
var _vel_max := 0.0
var _t_acel := -1.0
var _t_acel_res := 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.WHITE)
	_construir_sala()
	_jugador.global_position = Vector2(-ANCHO / 2.0 + 120.0, -20.0)
	_ajustar_camara()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# ── construcción ─────────────────────────────────────────────────────────────
func _bloque(centro: Vector2, tam: Vector2, relleno: Color = Color.WHITE) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	cuerpo.position = centro
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = tam
	col.shape = forma
	cuerpo.add_child(col)
	var r := ColorRect.new()
	r.size = tam
	r.position = -tam / 2.0
	r.color = relleno
	cuerpo.add_child(r)
	# contorno gris para poder verlo sobre el fondo blanco
	for lado in [[Vector2(0, 0), Vector2(tam.x, 2)], [Vector2(0, tam.y - 2), Vector2(tam.x, 2)], [Vector2(0, 0), Vector2(2, tam.y)], [Vector2(tam.x - 2, 0), Vector2(2, tam.y)]]:
		var b := ColorRect.new()
		b.position = -tam / 2.0 + lado[0]
		b.size = lado[1]
		b.color = GRIS_FUERTE
		cuerpo.add_child(b)
	$Estructura.add_child(cuerpo)

func _construir_sala() -> void:
	var mitad := ANCHO / 2.0
	_bloque(Vector2(0, 32), Vector2(ANCHO + 64, 64))                       # suelo (cara superior en y=0)
	_bloque(Vector2(-mitad - 16, -ALTO / 2.0), Vector2(32, ALTO + 64))     # pared izquierda
	_bloque(Vector2(mitad + 16, -ALTO / 2.0), Vector2(32, ALTO + 64))      # pared derecha
	_bloque(Vector2(0, -ALTO - 16), Vector2(ANCHO + 64, 32))               # techo
	for p in PLATAFORMAS:
		_bloque(Vector2(p[0], -p[1] - 4), Vector2(p[2], 8))
	# columna de pared para probar salto de pared / altura máxima
	_bloque(Vector2(mitad - 200, -64), Vector2(32, 128))
	_rejilla.queue_redraw()

func _ajustar_camara() -> void:
	var cam: Camera2D = _jugador.get_node_or_null("Camera2D")
	if cam == null:
		return
	cam.limit_left = int(-ANCHO / 2.0)
	cam.limit_right = int(ANCHO / 2.0)
	cam.limit_top = -ALTO
	cam.limit_bottom = 64
	cam.zoom = Vector2(2.2, 2.2)

# ── entrada ──────────────────────────────────────────────────────────────────
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.keycode:
		KEY_R:
			_jugador.global_position = Vector2(-ANCHO / 2.0 + 120.0, -20.0)
			_jugador.velocity = Vector2.ZERO
		KEY_T:
			Engine.time_scale = 1.0 if Engine.time_scale < 1.0 else 0.25
		KEY_G:
			_rejilla.visible = not _rejilla.visible
		KEY_M:
			_rec_alt = 0.0
			_rec_dist = 0.0
			_vel_max = 0.0

# ── medición ─────────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	var j: CharacterBody2D = _jugador as CharacterBody2D
	if j == null:
		return
	var en_suelo := j.is_on_floor()
	if en_suelo:
		_base_y = j.global_position.y   # altura de los pies en reposo = 0 px
	var vx := absf(j.velocity.x)
	# velocidad máxima y tiempo de aceleración (0 → 95 % de max_speed)
	if not j.is_dashing and en_suelo:
		_vel_max = maxf(_vel_max, vx)   # solo carrera: el dash no cuenta
	if en_suelo and not j.is_dashing:
		if vx > 1.0 and _t_acel < 0.0:
			_t_acel = 0.0
		if _t_acel >= 0.0:
			_t_acel += delta
			if vx >= j.max_speed * 0.95:
				_t_acel_res = _t_acel
				_t_acel = -1.0
		if vx < 1.0:
			_t_acel = -1.0
	# salto: despega al dejar el suelo, aterriza al volver a tocarlo
	if not en_suelo and not _en_aire and j.velocity.y < 0.0:
		_en_aire = true
		_y_inicio = j.global_position.y
		_x_inicio = j.global_position.x
		_t_aire = 0.0
		_y_min = _y_inicio
	if _en_aire:
		_t_aire += delta
		_y_min = minf(_y_min, j.global_position.y)
		if en_suelo:
			_en_aire = false
			_salto_alt = _y_inicio - _y_min
			_salto_tiempo = _t_aire
			_salto_dist = absf(j.global_position.x - _x_inicio)
			_rec_alt = maxf(_rec_alt, _salto_alt)
			_rec_dist = maxf(_rec_dist, _salto_dist)
	# dash
	if j.is_dashing and not _dash_prev:
		_dash_x0 = j.global_position.x
		_dash_t = 0.0
		_dash_pico = 0.0
	if j.is_dashing:
		_dash_t += delta
		_dash_pico = maxf(_dash_pico, vx)
	if _dash_prev and not j.is_dashing:
		_dash_dist = absf(j.global_position.x - _dash_x0)
		_dash_dur = _dash_t
		_dash_vel = _dash_pico
	_dash_prev = j.is_dashing
	_actualizar_panel(j)

func _actualizar_panel(j: CharacterBody2D) -> void:
	var altura_actual := _base_y - j.global_position.y
	var estado: Array[String] = []
	for par in [["is_attacking", "ATACANDO"], ["is_dashing", "DASH"], ["is_using_skill", "HABILIDAD"], ["is_hit", "GOLPEADO"]]:
		if j.get(par[0]):
			estado.append(par[1])
	if j.is_on_floor():
		estado.append("EN SUELO")
	else:
		estado.append("EN AIRE")
	var t := ""
	t += "SALA DE PRUEBAS    FPS %d    tiempo x%.2f\n" % [Engine.get_frames_per_second(), Engine.time_scale]
	t += "──────────────────────────────────────\n"
	t += "POSICIÓN   x %7.1f   altura %6.1f px\n" % [j.global_position.x, altura_actual]
	t += "VELOCIDAD  x %7.1f   y %7.1f px/s\n" % [j.velocity.x, j.velocity.y]
	t += "ESTADO     %s\n" % " · ".join(estado)
	t += "SALTOS     restantes %d de %d\n" % [j.jumps_left, j.max_jumps]
	t += "──────────────────────────────────────\n"
	t += "CARRERA    máx medida %6.1f / %.0f px/s\n" % [_vel_max, j.max_speed]
	t += "           aceleración a 95 %%: %.3f s\n" % _t_acel_res
	t += "──────────────────────────────────────\n"
	t += "ÚLTIMO SALTO   altura %5.1f px   alcance %5.1f px\n" % [_salto_alt, _salto_dist]
	t += "               en el aire %.3f s\n" % _salto_tiempo
	t += "RÉCORD         altura %5.1f px   alcance %5.1f px\n" % [_rec_alt, _rec_dist]
	t += "CONFIG        salto %.0f px · subida %.3f s · bajada %.3f s\n" % [j.jump_height, j.jump_time_to_peak, j.jump_time_to_descent]
	t += "──────────────────────────────────────\n"
	t += "ÚLTIMO DASH    distancia %5.1f px   duración %.3f s\n" % [_dash_dist, _dash_dur]
	t += "               velocidad pico %.0f px/s\n" % _dash_vel
	t += "──────────────────────────────────────\n"
	t += "R reiniciar · T cámara lenta · G cuadrícula · M borrar récords"
	_panel.text = t
