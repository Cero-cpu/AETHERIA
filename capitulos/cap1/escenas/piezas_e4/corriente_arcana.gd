extends Line2D
## Corriente arcana: línea ondulante teal/violeta que fluye por la calle. Grupo "corrientes".
## apagar() la vuelve gris plateado y la calma (escena 4: las luces fallan).

@export var x_ini := -150.0
@export var x_fin := 1650.0
@export var amplitud := 1.6
@export var longitud_onda := 70.0
@export var velocidad := 1.4
@export var paso := 12.0
@export var color_a := Color("#4FE3D0")
@export var color_b := Color("#B58CFF")

const GRIS := Color("#C9D3E0")
var _t := 0.0
var _gris := 0.0
var _fase := 0.0
var _amp := 1.0

func _ready() -> void:
	add_to_group("corrientes")
	_fase = randf() * TAU
	gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([color_a, color_b, color_a])
	_actualizar_color()
	for x in range(0, int((x_fin - x_ini) / paso) + 1):
		add_point(Vector2(x_ini + x * paso, 0))

func _process(delta: float) -> void:
	_t += delta * velocidad * lerpf(1.0, 0.25, _gris)
	for i in get_point_count():
		var x := x_ini + i * paso
		var y := sin(x / longitud_onda * TAU + _t * 3.0 + _fase) * amplitud * _amp
		set_point_position(i, Vector2(x, y))
	# El tinte recorre la línea (efecto de flujo).
	gradient.offsets = PackedFloat32Array([0.0, fposmod(_t * 0.25, 1.0) * 0.8 + 0.1, 1.0])

func _actualizar_color() -> void:
	gradient.colors = PackedColorArray([color_a.lerp(GRIS, _gris), color_b.lerp(GRIS, _gris), color_a.lerp(GRIS, _gris)])

func set_gris(v: float) -> void:
	_gris = v
	_amp = lerpf(1.0, 0.35, v)
	_actualizar_color()

func apagar(dur := 1.2) -> void:
	var tw := create_tween()
	tw.tween_method(set_gris, _gris, 1.0, dur)
