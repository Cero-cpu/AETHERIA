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
@export var radio := 17.0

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

const ROSA := Color("#F28CC0")
const ROSA_CLARO := Color("#FFD6EC")

## Contorno de corazón (centro aproximado en el origen), `r` ≈ medio ancho.
func _corazon(r: float, centro := Vector2.ZERO) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(centro + Vector2(x, y + 1.5) * (r / 16.0))
	return pts

func _draw() -> void:
	var s := _aparicion
	var r := radio * s * (1.0 + 0.12 * _rebote * sin(_t * 40.0))
	if expuesto:
		# corazón expuesto: late (doble latido) y brilla en rosa perla
		var lat := pow(maxf(sin(_t * 7.0), 0.0), 6.0) + 0.6 * pow(maxf(sin(_t * 7.0 - 0.9), 0.0), 6.0)
		var rr := r * (1.0 + 0.18 * lat)
		PixelDibujo.poligono(self, _corazon(rr * 1.7), Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.16 + 0.14 * lat), 1.0)
		PixelDibujo.poligono(self, _corazon(rr * 1.18), Color(0.25, 0.08, 0.22, 0.95), 1.0)
		PixelDibujo.poligono(self, _corazon(rr), ROSA, 1.0)
		PixelDibujo.poligono(self, _corazon(rr * 0.55, Vector2(-rr * 0.15, -rr * 0.12)), ROSA_CLARO, 1.0)
		PixelDibujo.disco(self, Vector2(-rr * 0.45, -rr * 0.45), maxf(rr * 0.16, 1.0), Color.WHITE, 1.0)
		# arco de tiempo restante
		PixelDibujo.arco(self, Vector2.ZERO, r * 1.75, -PI * 0.5, -PI * 0.5 + TAU * clampf(_t_exp / tiempo_expuesto, 0.0, 1.0), LAVANDA)
		_etiqueta("¡ATK!", r, Color(1.0, 0.95, 0.6))
		# barra de vida
		var f := clampf(vida / vida_max, 0.0, 1.0)
		draw_rect(Rect2(-13, r * 1.6 + 5, 26, 3), Color(0.05, 0.03, 0.15, 0.9))
		draw_rect(Rect2(-12, r * 1.6 + 6, 24 * f, 1), ROSA_CLARO)
	else:
		_etiqueta("HAB", r, Color(0.8, 0.9, 1.0))
		# corazón escudado: cristal índigo apagado dentro de una jaula plateada que gira
		PixelDibujo.poligono(self, _corazon(r * 1.45), Color(INDIGO.r, INDIGO.g, INDIGO.b, 0.35), 1.0)
		PixelDibujo.poligono(self, _corazon(r * 1.12), Color(0.06, 0.04, 0.18, 0.95), 1.0)
		PixelDibujo.poligono(self, _corazon(r), Color(0.16, 0.1, 0.36, 1.0), 1.0)
		PixelDibujo.poligono(self, _corazon(r * 0.45), Color(VIOLETA.r, VIOLETA.g, VIOLETA.b, 0.6 + 0.2 * sin(_t * 2.0)), 1.0)
		for k in 2:
			var pts := PackedVector2Array()
			var rk := r * (1.5 + 0.3 * k)
			for i in 7:
				pts.append(Vector2.from_angle(_t * (1.2 if k == 0 else -0.8) + i * TAU / 6.0) * rk)
			PixelDibujo.polilinea(self, pts, Color(PLATA.r, PLATA.g, PLATA.b, 0.85 - 0.3 * k))
	if _flash > 0.0:
		PixelDibujo.poligono(self, _corazon(r * 1.5), Color(1, 1, 1, 0.7 * _flash), 1.0)
	for c in _chispas:
		var col := ROSA_CLARO if c["plata"] else LAVANDA
		draw_rect(Rect2(c["p"] - Vector2(1, 1), Vector2(2, 2)), Color(col.r, col.g, col.b, 1.0 - c["t"] / 0.4))

## Etiqueta a la izquierda del punto (lado libre del jefe): indica qué botón usar ahora.
func _etiqueta(texto: String, r: float, col: Color) -> void:
	var rebote := roundf(sin(_t * 6.0) * 2.0)
	var ancho := 44.0
	var x := -r * 1.7 - ancho + rebote
	var f := ThemeDB.fallback_font
	draw_rect(Rect2(x, -9.0, ancho, 17.0), Color(0.04, 0.02, 0.14, 0.9))
	draw_rect(Rect2(x, -9.0, ancho, 17.0), col, false, 1.0)
	draw_string(f, Vector2(x, 4.0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, 13, col)
	PixelDibujo.poligono(self, PackedVector2Array([Vector2(x + ancho, -4.0), Vector2(x + ancho, 4.0), Vector2(x + ancho + 5.0, 0.0)]), col)
