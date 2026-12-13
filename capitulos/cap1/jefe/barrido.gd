class_name Barrido
extends Area2D
## Rayo horizontal que cruza la arena. Alto = pasa por encima de la cabeza de Vespera
## (quedarse en el suelo); bajo = a ras de suelo (saltar o dash).
## Origen del nodo = (x del jefe, y del suelo).

const PLATA := Color("#C9D3E0")
const VIOLETA := Color("#8C6BE0")
const LAVANDA := Color("#CDBBFF")

var dano := 14.0
var aviso := 0.8
var duracion := 0.45
var alto := false
var _y0 := -16.0 # borde superior (local)
var _y1 := 0.0   # borde inferior
var _x_fin := -300.0 # local, hacia donde llega el rayo
var _t := 0.0
var _activo := false
var _golpeo := false

func configurar(es_alto: bool, x_fin_global: float, aviso_s: float, dur: float, dano_c: float) -> void:
	alto = es_alto
	aviso = aviso_s
	duracion = dur
	dano = dano_c
	if alto:
		_y0 = -92.0
		_y1 = -52.0
	else:
		_y0 = -15.0
		_y1 = 0.0
	_x_fin = x_fin_global - global_position.x
	var cs := get_node("CollisionShape2D") as CollisionShape2D
	var r := RectangleShape2D.new()
	r.size = Vector2(absf(_x_fin), _y1 - _y0)
	cs.shape = r
	cs.position = Vector2(_x_fin * 0.5, (_y0 + _y1) * 0.5)

var _cuerpos: Array = [] # cuerpos solapados (por señales: get_overlapping_bodies falla con monitoring recién cambiado)

func _ready() -> void:
	monitoring = false
	body_entered.connect(func(b: Node2D): _cuerpos.append(b))
	body_exited.connect(func(b: Node2D): _cuerpos.erase(b))
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _physics_process(delta: float) -> void:
	_t += delta
	if not _activo:
		if _t >= aviso:
			_activo = true
			_t = 0.0
			set_deferred("monitoring", true)
	else:
		if not _golpeo:
			for b in _cuerpos:
				if is_instance_valid(b) and b.is_in_group("player") and b.has_method("recibir_dano"):
					_golpeo = true
					b.recibir_dano(dano, global_position)
					break
		if _t >= duracion:
			queue_free()
	queue_redraw()

const ROJO := Color("#FF5A6E")

func _draw() -> void:
	var x0 := minf(0.0, _x_fin)
	var w := absf(_x_fin)
	var h := _y1 - _y0
	if not _activo:
		var p := clampf(_t / aviso, 0.0, 1.0)
		var parp := 0.5 + 0.5 * sin(_t * 26.0)
		draw_rect(Rect2(x0, _y0, w, h), Color(ROJO.r, ROJO.g, ROJO.b, 0.12 + 0.30 * p * parp))
		draw_rect(Rect2(x0, _y0, w, 2.0), Color(ROJO.r, ROJO.g, ROJO.b, 0.6 + 0.4 * parp))
		draw_rect(Rect2(x0, _y1 - 2.0, w, 2.0), Color(ROJO.r, ROJO.g, ROJO.b, 0.6 + 0.4 * parp))
		# flechas: abajo = quédate en el suelo (alto); arriba = salta (bajo)
		var sentido := 1.0 if alto else -1.0
		for i in int(w / 60.0):
			var cx := x0 + 30.0 + i * 60.0
			var cy := (_y0 + _y1) * 0.5
			var pts := PackedVector2Array([Vector2(cx - 5, cy - 3 * sentido), Vector2(cx, cy + 3 * sentido), Vector2(cx + 5, cy - 3 * sentido)])
			PixelDibujo.polilinea(self, pts, Color(1.0, 0.8, 0.82, 0.55 * parp + 0.4), 1)
		var texto := "¡QUÉDATE EN EL SUELO!" if alto else "¡SALTA!"
		draw_string(ThemeDB.fallback_font, Vector2(x0 + w * 0.5 - 90.0, _y0 - 8.0), texto, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 14, Color(1.0, 0.85, 0.87, 0.6 + 0.4 * parp))
		draw_rect(Rect2(-6, _y0 - 2, 8, h + 4), Color(PLATA.r, PLATA.g, PLATA.b, 0.4 * p))
	else:
		var k := clampf(_t / duracion, 0.0, 1.0)
		var e := 1.0 - k * k
		var halo := 4.0
		draw_rect(Rect2(x0, _y0 - halo, w, h + halo * 2.0), Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.4 * e))
		draw_rect(Rect2(x0, _y0, w, h), Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.85 * e))
		draw_rect(Rect2(x0, _y0 + h * 0.3, w, h * 0.4), Color(1, 1, 1, e))
		for i in 14:
			var xx := x0 + fposmod(i * 41.0 + _t * 500.0, w)
			draw_rect(Rect2(xx, _y0 - 3 + randf() * (h + 6), 3, 1), PLATA)
