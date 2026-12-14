extends Line2D
## Luz natural de la calle de Lumenar. Conserva el nombre y la API de la antigua corriente arcana
## (grupo "corrientes", apagar(), set_gris()), pero ya no dibuja una línea: según su altura monta una capa.
##   y = -2  -> CALLE: matas de pasto y flores-farol con pulso dorado lento.
##   y = -6  -> MEDIA: luciérnagas que parpadean y derivan en curvas de Lissajous.
##   y = -11 -> ALTA : haces de luz diagonales desde el cielo, aditivos y casi transparentes.
## apagar(): las luces fallan (escena 4). Un solo _process por capa y sin shaders (pensado para móvil).

enum Capa { CALLE, MEDIA, ALTA }

const TEX_PASTO := preload("res://assets/cap1/efectos/pasto_luz.png")
const TEX_FLOR := preload("res://assets/cap1/efectos/flor_farol.png")
const TEX_LUCIERNAGA := preload("res://assets/cap1/efectos/luciernaga_luz.png")
const TEX_HAZ := preload("res://assets/cap1/efectos/haz_luz.png")

const GRIS := Color("#C9D3E0")
const SEPARACION_CALLE := 48.0
const NUM_LUCIERNAGAS := 14
const NUM_HACES := 5
const ALTO_HAZ := 224.0

@export var x_ini := -150.0
@export var x_fin := 1650.0

var _capa := Capa.CALLE
var _t := 0.0
var _gris := 0.0
var _nodos: Array[Sprite2D] = []
var _datos: Array[Dictionary] = []
var _mat_aditivo: CanvasItemMaterial

func _ready() -> void:
	add_to_group("corrientes")
	clear_points()
	width = 0.0
	modulate = Color.WHITE   # la escena la dejaba al 60 %: cada capa gestiona su propio alfa
	var y := roundi(position.y)
	_capa = Capa.CALLE if y >= -3 else (Capa.MEDIA if y >= -8 else Capa.ALTA)
	_mat_aditivo = CanvasItemMaterial.new()
	_mat_aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040 + y
	match _capa:
		Capa.CALLE: _montar_calle(rng)
		Capa.MEDIA: _montar_luciernagas(rng)
		Capa.ALTA: _montar_haces(rng)

func _nuevo_sprite(tex: Texture2D, hframes: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = hframes
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	_nodos.append(s)
	return s

func _montar_calle(rng: RandomNumberGenerator) -> void:
	var x := x_ini + 20.0
	var i := 0
	while x < x_fin:
		var flor := i % 2 == 1
		var s := _nuevo_sprite(TEX_FLOR if flor else TEX_PASTO, 3)
		s.frame = rng.randi_range(0, 2)
		var alto := 7.0 if flor else 5.0
		s.offset = Vector2(-3.0, -alto)
		s.position = Vector2(roundf(x + rng.randf_range(-8.0, 8.0)), 0.0)
		_datos.append({"flor": flor, "fase": rng.randf() * TAU, "x": s.position.x})
		x += SEPARACION_CALLE
		i += 1

func _montar_luciernagas(rng: RandomNumberGenerator) -> void:
	for i in NUM_LUCIERNAGAS:
		var s := _nuevo_sprite(TEX_LUCIERNAGA, 4)
		s.offset = Vector2(-2.0, -2.0)
		s.material = _mat_aditivo
		var f := Vector2(rng.randf_range(0.18, 0.42), rng.randf_range(0.2, 0.5))
		_datos.append({
			"base": Vector2(lerpf(x_ini + 60.0, x_fin - 60.0, (i + rng.randf_range(0.1, 0.9)) / NUM_LUCIERNAGAS), rng.randf_range(-70.0, -18.0)),
			"amp": Vector2(rng.randf_range(10.0, 26.0), rng.randf_range(5.0, 14.0)),
			"frec": f, "fase": Vector2(rng.randf() * TAU, rng.randf() * TAU),
			"parpadeo": rng.randf_range(0.5, 1.1), "off": rng.randf() * 4.0, "caida": 0.0,
		})
		s.position = _datos[i].base

func _montar_haces(rng: RandomNumberGenerator) -> void:
	for i in NUM_HACES:
		var s := _nuevo_sprite(TEX_HAZ, 1)
		s.offset = Vector2(-22.0, -ALTO_HAZ)
		s.material = _mat_aditivo
		var a := rng.randf_range(0.06, 0.12)
		s.modulate = Color(1, 1, 1, a)
		var x := lerpf(x_ini + 80.0, x_fin - 80.0, (i + rng.randf_range(0.2, 0.8)) / NUM_HACES)
		_datos.append({"x": roundf(x), "alfa": a, "fase": rng.randf() * TAU})
		s.position = Vector2(roundf(x), 0.0)

func _process(delta: float) -> void:
	_t += delta
	match _capa:
		Capa.CALLE: _anim_calle()
		Capa.MEDIA: _anim_luciernagas(delta)
		Capa.ALTA: _anim_haces()

func _anim_calle() -> void:
	var viva := 1.0 - _gris
	for i in _nodos.size():
		var d := _datos[i]
		if not d.flor:
			_nodos[i].modulate = Color.WHITE.lerp(GRIS, _gris)
			continue
		var p := 0.5 + 0.5 * sin(_t * 0.9 + d.fase)   # pulso dorado lento
		var k := lerpf(0.85, 1.3, p * viva)
		var c := Color(k, k * 0.97, k * 0.8, 1.0)
		_nodos[i].modulate = c.lerp(GRIS, _gris)

func _anim_luciernagas(delta: float) -> void:
	for i in _nodos.size():
		var d := _datos[i]
		var s := _nodos[i]
		var ritmo := lerpf(1.0, 0.0, _gris)
		var p: Vector2 = d.base + Vector2(sin(_t * d.frec.x + d.fase.x) * d.amp.x, cos(_t * d.frec.y + d.fase.y) * d.amp.y) * ritmo
		if _gris > 0.0:
			d.caida += delta * 30.0 * _gris
			p.y = minf(p.y + d.caida, 0.0)
		s.position = p.round()
		s.frame = int(_t * 4.0 * d.parpadeo + d.off) % 4
		var a := 1.0 - clampf((_gris - 0.4) / 0.6, 0.0, 1.0)
		s.modulate = Color.WHITE.lerp(GRIS, _gris)
		s.modulate.a = a

func _anim_haces() -> void:
	for i in _nodos.size():
		var d := _datos[i]
		var s := _nodos[i]
		s.position.x = d.x + roundf(sin(_t * 0.4 + d.fase) * 2.0)
		s.modulate.a = d.alfa * (1.0 - _gris)

func set_gris(v: float) -> void:
	_gris = clampf(v, 0.0, 1.0)

func apagar(dur := 1.2) -> void:
	var tw := create_tween()
	tw.tween_method(set_gris, _gris, 1.0, dur)
