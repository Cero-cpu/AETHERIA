extends Node
## Autoload «Juice»: hitstop, screen shake (trauma), flash de sprite y háptica.
##   Juice.golpe_recibido(jugador)   Juice.golpe_dado(enemigo)   Juice.muerte_enemigo(enemigo)
##   Juice.shake(0.4)   Juice.hitstop(0.06)   Juice.flash(sprite)   Juice.vibrar(30)
## La vibración se activa/desactiva con Juice.set_vibracion() y se guarda en user://juice.cfg.

const GUARDADO := "user://juice.cfg"
const FLASH_SHADER := preload("res://sistemas/juice/flash_blanco.gdshader")
const HITSTOP_MAX := 0.12
const HITSTOP_ESCALA := 0.03

var vibracion_activa := true

var _fin_hitstop_ms := 0
var _hitstop_activo := false
var _escala_previa := 1.0
var _camara: Camera2D = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(GUARDADO) == OK:
		vibracion_activa = bool(cfg.get_value("ajustes", "vibracion", true))

# ---------------------------------------------------------------- hitstop

## Congela el juego `dur` s (reales). Seguro ante solapes (gana el que termina más tarde) y ante pausa.
func hitstop(dur: float) -> void:
	if dur <= 0.0 or get_tree() == null or get_tree().paused:
		return
	dur = minf(dur, HITSTOP_MAX)
	var fin := Time.get_ticks_msec() + int(dur * 1000.0)
	if not _hitstop_activo:
		_escala_previa = Engine.time_scale if Engine.time_scale >= 0.5 else 1.0
		_hitstop_activo = true
		Engine.time_scale = HITSTOP_ESCALA
	_fin_hitstop_ms = maxi(_fin_hitstop_ms, fin)

func cancelar_hitstop() -> void:
	if _hitstop_activo:
		_hitstop_activo = false
		Engine.time_scale = _escala_previa
	_fin_hitstop_ms = 0

func _process(_delta: float) -> void:
	# Reloj real (ticks): funciona aunque time_scale sea ~0 y aunque el árbol esté en pausa.
	if _hitstop_activo and (Time.get_ticks_msec() >= _fin_hitstop_ms or get_tree().paused):
		cancelar_hitstop()

func _exit_tree() -> void:
	cancelar_hitstop()

# ---------------------------------------------------------------- shake

## Añade trauma (0..1) a la cámara activa; la amplitud es proporcional a trauma².
func shake(trauma: float, decaimiento := 1.8) -> void:
	var cam := _camara_activa()
	if cam:
		cam.call("agregar_trauma", trauma, decaimiento)

func _camara_activa() -> Camera2D:
	if _camara == null or not is_instance_valid(_camara) or not _camara.is_inside_tree():
		_camara = null
		var vp := get_viewport()
		var c: Camera2D = vp.get_camera_2d() if vp else null
		if c and c.has_method("agregar_trauma"):
			_camara = c
	return _camara

# ---------------------------------------------------------------- flash

## Flash blanco de un sprite. Si ya tiene otro material (dash, shader propio) no lo pisa.
func flash(sprite: CanvasItem, dur := 0.14) -> void:
	if sprite == null or not is_instance_valid(sprite) or not sprite.is_inside_tree():
		return
	if sprite.material != null and not sprite.has_meta("_juice_flash"):
		return
	var mat: ShaderMaterial
	if sprite.has_meta("_juice_flash"):
		mat = sprite.get_meta("_juice_flash")
	else:
		mat = ShaderMaterial.new()
		mat.shader = FLASH_SHADER
		sprite.set_meta("_juice_flash", mat)
	sprite.material = mat
	mat.set_shader_parameter("flash", 1.0)
	var tw := sprite.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("flash", v), 1.0, 0.0, dur)
	tw.finished.connect(func():
		if is_instance_valid(sprite) and sprite.material == mat:
			sprite.material = null)

# ---------------------------------------------------------------- háptica

func vibrar(ms: int) -> void:
	if vibracion_activa and (OS.has_feature("mobile") or OS.has_feature("android")):
		Input.vibrate_handheld(ms)

func set_vibracion(activa: bool) -> void:
	vibracion_activa = activa
	var cfg := ConfigFile.new()
	cfg.load(GUARDADO)
	cfg.set_value("ajustes", "vibracion", activa)
	cfg.save(GUARDADO)
	if activa:
		vibrar(30)

# ---------------------------------------------------------------- combos listos para usar

func golpe_recibido(jugador: Node) -> void:
	shake(0.45)
	hitstop(0.07)
	vibrar(45)
	if jugador and "animated_sprite" in jugador:
		flash(jugador.animated_sprite)

func golpe_dado(_enemigo: Node) -> void:
	hitstop(0.035)
	shake(0.12)
	vibrar(15)

func muerte_enemigo(_enemigo: Node) -> void:
	hitstop(0.06)
	shake(0.25)
	vibrar(25)
