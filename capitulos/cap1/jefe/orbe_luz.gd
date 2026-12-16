class_name OrbeLuz
extends Area2D
## Orbe de luz de la Guardiana (fase mágica): aparece en sus manos y crece mientras apunta
## (línea roja de aviso hacia Vespera); al terminar el aviso sale en línea recta hacia donde estaba ella.
## Se esquiva con salto o dash. Origen del nodo = centro del orbe.

const ROJO := Color("#FF5A6E")
const LAVANDA := Color("#CDBBFF")

var dano := 12.0
var aviso := 0.6
var velocidad := 200.0
var objetivo: Node2D
var x_limite_izq := -99999.0
var x_limite_der := 99999.0

var _dir := Vector2.LEFT
var _t := 0.0
var _activo := false
var _golpeo := false
var _cuerpos: Array = [] # cuerpos solapados (por señales, como OndaSuelo)

func configurar(destino: Node2D, aviso_s: float, vel: float, dano_c: float, izq: float, der: float) -> void:
	objetivo = destino
	aviso = aviso_s
	velocidad = vel
	dano = dano_c
	x_limite_izq = izq
	x_limite_der = der
	_apuntar()

func _ready() -> void:
	monitoring = false
	body_entered.connect(func(b: Node2D): _cuerpos.append(b))
	body_exited.connect(func(b: Node2D): _cuerpos.erase(b))
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ZERO

## Apunta al centro del cuerpo de Vespera (no a sus pies).
func _apuntar() -> void:
	if objetivo and is_instance_valid(objetivo):
		var d := objetivo.global_position + Vector2(0, -26) - global_position
		if d.length() > 1.0:
			_dir = d.normalized()

func _physics_process(delta: float) -> void:
	_t += delta
	if not _activo:
		scale = Vector2.ONE * clampf(_t / aviso, 0.0, 1.0)
		_apuntar()
		if _t >= aviso:
			_activo = true
			scale = Vector2.ONE
			set_deferred("monitoring", true)
			Audio.sfx("hechizo_impacto", -10.0)
		queue_redraw()
		return
	global_position += _dir * velocidad * delta
	if not _golpeo:
		for b in _cuerpos:
			if is_instance_valid(b) and b.is_in_group("player") and b.has_method("recibir_dano"):
				_golpeo = true
				b.recibir_dano(dano, global_position)
				_disipar()
				return
	var fuera := global_position.x < x_limite_izq - 40.0 or global_position.x > x_limite_der + 40.0
	if fuera or _t > 4.0:
		queue_free()
	queue_redraw()

func _disipar() -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE * 1.8, 0.18)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(queue_free)

func _draw() -> void:
	if _activo:
		return
	# línea de puntería roja que parpadea (lo rojo es peligro)
	var parp := 0.5 + 0.5 * sin(_t * 28.0)
	var inv := 1.0 / maxf(scale.x, 0.05)   # se dibuja en espacio local escalado
	var color := Color(ROJO.r, ROJO.g, ROJO.b, 0.35 + 0.45 * parp)
	draw_dashed_line(Vector2.ZERO, _dir * 260.0 * inv, color, inv, 6.0 * inv)
