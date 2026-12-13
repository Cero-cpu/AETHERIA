class_name PuntoVulnerable
extends Area2D
## Punto débil del Guardián. Escudado hasta recibir aplicar_stun() (Sello Astral / Chasquido);
## entonces queda expuesto `tiempo_expuesto` s y solo en ese lapso recibir_dano() hace efecto.
## También recibe proyectiles arcanos (área con propiedad `dano`) por su Hurtbox.

signal destruido(punto: PuntoVulnerable)
signal vida_cambiada(vida: float, vida_max: float)
signal expuesto_cambiado(expuesto: bool)

const PLATA := Color("#C9D3E0")
const VIOLETA := Color("#8C6BE0")
const INDIGO := Color("#2A1B6A")
const LAVANDA := Color("#CDBBFF")

@export var vida_max := 60.0
@export var tiempo_expuesto := 4.0
@export var radio := 13.0

var vida := 60.0
var expuesto := false
var muerto := false
var _t_exp := 0.0
var _t := 0.0
var _flash := 0.0
var _rebote := 0.0
var _aparicion := 0.0
var _chispas: Array = []

func _ready() -> void:
	vida = vida_max
	add_to_group("enemigos")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 3
	area_entered.connect(_on_area_entered)

func _process(delta: float) -> void:
	_t += delta
	_aparicion = minf(_aparicion + delta * 2.5, 1.0)
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_rebote = maxf(_rebote - delta * 5.0, 0.0)
	if expuesto:
		_t_exp -= delta
		if _t_exp <= 0.0:
			_set_expuesto(false)
	for c in _chispas:
		c["t"] += delta
		c["p"] += c["v"] * delta
	_chispas = _chispas.filter(func(c): return c["t"] < 0.4)
	queue_redraw()

## Contrato de enemigos: el Sello Astral y el Chasquido lo exponen.
func aplicar_stun(_duracion: float = 0.4) -> void:
	if muerto:
		return
	if not expuesto:
		_set_expuesto(true)
	_t_exp = tiempo_expuesto

func recibir_dano(cantidad: float, origen: Vector2 = Vector2.ZERO) -> void:
	if muerto:
		return
	if not expuesto:
		_rebote = 1.0
		_lanzar_chispas(origen, 5, false)
		return
	vida = maxf(vida - cantidad, 0.0)
	_flash = 1.0
	Juice.golpe_dado(self)
	_lanzar_chispas(origen, 8, true)
	vida_cambiada.emit(vida, vida_max)
	if vida <= 0.0:
		_destruir()

func _set_expuesto(v: bool) -> void:
	if expuesto == v:
		return
	expuesto = v
	expuesto_cambiado.emit(v)

func _on_area_entered(a: Area2D) -> void:
	# proyectil arcano de Vespera: tiene `dano` y se destruye al impactar
	if a.owner is PersonajeBase or not ("dano" in a):
		return
	if a.has_meta("consumido"):
		return
	a.set_meta("consumido", true)
	recibir_dano(float(a.get("dano")), a.global_position)
	if a.has_method("_destruir"):
		a.call("_destruir")
	else:
		a.queue_free()

func _lanzar_chispas(origen: Vector2, n: int, plata: bool) -> void:
	var dir0 := (global_position - origen).normalized() if origen != Vector2.ZERO else Vector2.UP
	for i in n:
		var ang := dir0.angle() + randf_range(-1.2, 1.2)
		_chispas.append({"p": Vector2.ZERO, "v": Vector2.from_angle(ang) * randf_range(40, 110), "t": 0.0, "plata": plata})

func _destruir() -> void:
	muerto = true
	monitoring = false
	monitorable = false
	remove_from_group("enemigos")
	destruido.emit(self)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.8, 1.8), 0.25).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)

func _draw() -> void:
	var s := _aparicion
	var r := radio * s * (1.0 + 0.12 * _rebote * sin(_t * 40.0))
	if expuesto:
		var pul := 0.5 + 0.5 * sin(_t * 8.0)
		draw_circle(Vector2.ZERO, r * 1.9, Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.18 + 0.12 * pul))
		draw_circle(Vector2.ZERO, r * 1.2, Color(PLATA.r, PLATA.g, PLATA.b, 0.5))
		draw_circle(Vector2.ZERO, r * 0.8, Color(1.0, 1.0, 1.0, 1.0))
		# arco de tiempo restante
		draw_arc(Vector2.ZERO, r * 1.55, -PI * 0.5, -PI * 0.5 + TAU * clampf(_t_exp / tiempo_expuesto, 0.0, 1.0), 32, LAVANDA, 2.0)
		# barra de vida
		var f := clampf(vida / vida_max, 0.0, 1.0)
		draw_rect(Rect2(-13, r * 1.6 + 5, 26, 3), Color(0.05, 0.03, 0.15, 0.9))
		draw_rect(Rect2(-12, r * 1.6 + 6, 24 * f, 1), PLATA)
	else:
		# escudo: orbe índigo con hexágono giratorio
		draw_circle(Vector2.ZERO, r * 1.5, Color(INDIGO.r, INDIGO.g, INDIGO.b, 0.35))
		draw_circle(Vector2.ZERO, r, Color(0.09, 0.06, 0.28, 0.95))
		draw_circle(Vector2.ZERO, r * 0.4, Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.7))
		for k in 2:
			var pts := PackedVector2Array()
			var rr := r * (1.25 + 0.3 * k)
			for i in 7:
				pts.append(Vector2.from_angle(_t * (1.2 if k == 0 else -0.8) + i * TAU / 6.0) * rr)
			draw_polyline(pts, Color(PLATA.r, PLATA.g, PLATA.b, 0.85 - 0.3 * k), 1.5)
	if _flash > 0.0:
		draw_circle(Vector2.ZERO, r * 1.6, Color(1, 1, 1, 0.7 * _flash))
	for c in _chispas:
		var col := PLATA if c["plata"] else LAVANDA
		draw_rect(Rect2(c["p"] - Vector2(1, 1), Vector2(2, 2)), Color(col.r, col.g, col.b, 1.0 - c["t"] / 0.4))
