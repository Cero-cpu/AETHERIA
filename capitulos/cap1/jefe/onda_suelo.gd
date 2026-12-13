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

const ROJO := Color("#FF5A6E")

func _draw() -> void:
	if not _activa:
		var p := clampf(_t / aviso, 0.0, 1.0)
		var parp := 0.5 + 0.5 * sin(_t * 28.0)
		# franja de aviso a lo largo del suelo
		var largo := largo_aviso * dir
		draw_rect(Rect2(minf(0.0, largo), -6.0, absf(largo), 6.0), Color(ROJO.r, ROJO.g, ROJO.b, 0.18 + 0.32 * parp))
		draw_rect(Rect2(minf(0.0, largo), -2.0, absf(largo), 2.0), Color(ROJO.r, ROJO.g, ROJO.b, 0.6 + 0.4 * parp))
		# chevrones que avanzan indicando el sentido
		for i in 6:
			var cx := dir * (fposmod(_t * 220.0 + i * 46.0, 280.0))
			var a := 0.7 * (1.0 - absf(cx) / 280.0)
			var pts := PackedVector2Array([Vector2(cx - dir * 5.0, -10.0), Vector2(cx, -5.0), Vector2(cx - dir * 5.0, 0.0)])
			PixelDibujo.polilinea(self, pts, Color(1.0, 0.75, 0.78, clampf(a * 1.3, 0.0, 1.0)), 1)
		# texto: cómo evitarla
		var fuente := ThemeDB.fallback_font
		var tx := dir * 120.0
		draw_string(fuente, Vector2(tx - 28.0, -22.0), "¡SALTA!", HORIZONTAL_ALIGNMENT_CENTER, 56.0, 12, Color(1.0, 0.85, 0.87, 0.55 + 0.45 * parp))
		# se carga en el origen
		PixelDibujo.disco(self, Vector2(0, -2), 4.0 + 8.0 * p, Color(PLATA.r, PLATA.g, PLATA.b, 0.45 * p))
	else:
		# cresta de energía: triángulos dentados con núcleo plateado
		var h := 24.0
		var w := 14.0
		var cola := -dir * 38.0
		var glow := PackedVector2Array([Vector2(cola, 0), Vector2(-dir * 6.0, -h * 0.6), Vector2(dir * w * 0.2, -h), Vector2(dir * w, -h * 0.35), Vector2(dir * w, 0)])
		PixelDibujo.poligono(self, glow, Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.7))
		var nuc := PackedVector2Array([Vector2(cola * 0.5, 0), Vector2(0, -h * 0.75), Vector2(dir * w * 0.7, -h * 0.25), Vector2(dir * w * 0.7, 0)])
		PixelDibujo.poligono(self, nuc, PLATA)
		for i in 5:
			var ox := -dir * (6.0 + i * 8.0 + fposmod(_t * 60.0, 8.0))
			draw_rect(Rect2(ox, -4.0 - 6.0 * sin(_t * 20.0 + i * 1.7) - 4.0, 2, 2), LAVANDA)
		PixelDibujo.linea(self, Vector2(cola, -2), Vector2(dir * w, -2), PLATA)
