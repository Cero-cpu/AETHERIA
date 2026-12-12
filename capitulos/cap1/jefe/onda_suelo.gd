class_name OndaSuelo
extends Area2D
## Onda de choque a ras de suelo del Guardián: aviso en el suelo y luego avanza.
## Origen del nodo = base de la onda, a nivel del suelo. Se esquiva saltando o con dash.

const PLATA := Color("#C9D3E0")
const VIOLETA := Color("#8C6BE0")
const INDIGO := Color("#2A1B6A")
const LAVANDA := Color("#CDBBFF")

var dano := 12.0
var dir := -1.0
var velocidad := 170.0
var aviso := 0.7
var largo_aviso := 300.0
var x_limite_izq := -99999.0
var x_limite_der := 99999.0

var _t := 0.0
var _activa := false
var _golpeo := false

func configurar(direccion: float, aviso_s: float, vel: float, dano_c: float, izq: float, der: float) -> void:
	dir = signf(direccion) if direccion != 0.0 else -1.0
	aviso = aviso_s
	velocidad = vel
	dano = dano_c
	x_limite_izq = izq
	x_limite_der = der
	largo_aviso = (global_position.x - izq) if dir < 0.0 else (der - global_position.x)

var _cuerpos: Array = [] # cuerpos solapados (por señales: get_overlapping_bodies falla con monitoring recién cambiado)

func _ready() -> void:
	monitoring = false
	body_entered.connect(func(b: Node2D): _cuerpos.append(b))
	body_exited.connect(func(b: Node2D): _cuerpos.erase(b))
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _physics_process(delta: float) -> void:
	_t += delta
	if not _activa:
		if _t >= aviso:
			_activa = true
			_t = 0.0
			set_deferred("monitoring", true)
		queue_redraw()
		return
	position.x += dir * velocidad * delta
	if not _golpeo:
		for b in _cuerpos:
			if is_instance_valid(b) and b.is_in_group("player") and b.has_method("recibir_dano"):
				_golpeo = true
				b.recibir_dano(dano, global_position)
				break
	if position.x < x_limite_izq - 20.0 or position.x > x_limite_der + 20.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	if not _activa:
		var p := clampf(_t / aviso, 0.0, 1.0)
		var parp := 0.5 + 0.5 * sin(_t * 28.0)
		# franja de aviso a lo largo del suelo
		var largo := largo_aviso * dir
		draw_rect(Rect2(minf(0.0, largo), -3.0, absf(largo), 3.0), Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.25 + 0.4 * parp))
		draw_rect(Rect2(minf(0.0, largo), -1.0, absf(largo), 1.0), Color(PLATA.r, PLATA.g, PLATA.b, 0.5 + 0.4 * parp))
		# chevrones que avanzan indicando el sentido
		for i in 6:
			var cx := dir * (fposmod(_t * 220.0 + i * 46.0, 280.0))
			var a := 0.7 * (1.0 - absf(cx) / 280.0)
			var pts := PackedVector2Array([Vector2(cx - dir * 5.0, -10.0), Vector2(cx, -5.0), Vector2(cx - dir * 5.0, 0.0)])
			draw_polyline(pts, Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, a), 1.5)
		# se carga en el origen
		draw_circle(Vector2(0, -2), 4.0 + 8.0 * p, Color(PLATA.r, PLATA.g, PLATA.b, 0.35 * p))
	else:
		# cresta de energía: triángulos dentados con núcleo plateado
		var h := 24.0
		var w := 14.0
		var cola := -dir * 38.0
		var glow := PackedVector2Array([Vector2(cola, 0), Vector2(-dir * 6.0, -h * 0.6), Vector2(dir * w * 0.2, -h), Vector2(dir * w, -h * 0.35), Vector2(dir * w, 0)])
		draw_colored_polygon(glow, Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.55))
		var nuc := PackedVector2Array([Vector2(cola * 0.5, 0), Vector2(0, -h * 0.75), Vector2(dir * w * 0.7, -h * 0.25), Vector2(dir * w * 0.7, 0)])
		draw_colored_polygon(nuc, PLATA)
		for i in 5:
			var ox := -dir * (6.0 + i * 8.0 + fposmod(_t * 60.0, 8.0))
			draw_rect(Rect2(ox, -4.0 - 6.0 * sin(_t * 20.0 + i * 1.7) - 4.0, 2, 2), LAVANDA)
		draw_line(Vector2(cola, 0), Vector2(dir * w, 0), PLATA, 1.5)
