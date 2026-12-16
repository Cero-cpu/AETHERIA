class_name PlataformasLuz
extends Node2D
## Repisas de luz natural de la arena del Guardián del Velo: tallos que brotan del suelo con una
## hoja luminosa encima. Se acumulan por fase (fase 1: bajas, fase 2: medias, fase 3: la alta)
## y se quedan fijas hasta limpiar(). Son de ida y vuelta (one-way): se sube desde abajo y se pisa encima.

const TEX_REPISA := preload("res://assets/cap1/efectos/repisa_velo.png")
const TEX_TALLO := preload("res://assets/cap1/efectos/tallo_velo.png")
const TEX_POLEN := preload("res://assets/cap1/efectos/polen_velo.png")

const GROSOR := 6.0              ## alto de la colisión
const FILA_SUPERFICIE := 4.0     ## fila del sprite (borde dorado) que coincide con la superficie
const ALTO_REPISA := 10.0
const DURACION_BROTE := 0.5
const DURACION_PARPADEO := 0.6

## [fase, x, y_superior, ancho]. Salto simple de Vespera ~ 56 px, doble ~ ver prueba_plataformas.
const TABLA: Array = [
	[1, 640.0, -40.0, 56.0],
	[1, 880.0, -40.0, 56.0],
	[2, 800.0, -84.0, 48.0],
	[2, 960.0, -84.0, 48.0],
	[3, 880.0, -128.0, 40.0],
]

## Desplazamiento horizontal de toda la tabla (la arena de prueba no está en la x de la plaza).
var desplazamiento_x := 0.0
var fase_actual := 0
var _plats: Array[Dictionary] = []   # {cuerpo, x, y, ancho, activa}
var _suelo_y := 0.0

func _ready() -> void:
	add_to_group("plataformas_jefe")

## Activa (acumulando) las plataformas de la fase n. Idempotente.
func activar_fase(n: int) -> void:
	if n <= fase_actual:
		return
	var primera := fase_actual
	fase_actual = n
	for fila in TABLA:
		if int(fila[0]) > primera and int(fila[0]) <= n:
			_crear(float(fila[1]) + desplazamiento_x, fila[2], fila[3])

## Lista [x, y_superior, ancho] de las plataformas existentes (para pruebas).
func tabla() -> Array:
	var r: Array = []
	for p in _plats:
		r.append([p.x, p.y, p.ancho])
	return r

## Superficie (y) de la plataforma activa bajo x más cercana al jugador, si éste está encima de ella;
## si no, devuelve `suelo`.
func superficie_en(x: float, y_jugador: float, suelo: float = 0.0) -> float:
	var mejor := suelo
	var hay := false
	for p in _plats:
		if not p.activa or absf(x - p.x) > p.ancho * 0.5 or y_jugador > p.y + 2.0:
			continue
		if not hay or p.y > mejor:
			mejor = p.y
			hay = true
	return mejor

## Desaparición: parpadeo, motas doradas y borrado. Solo se llama al terminar el jefe.
func limpiar() -> void:
	fase_actual = 0
	var lista := _plats.duplicate()
	_plats.clear()
	for p in lista:
		var cuerpo: StaticBody2D = p.cuerpo
		if not is_instance_valid(cuerpo):
			continue
		p.activa = false
		(cuerpo.get_node("Colision") as CollisionShape2D).set_deferred("disabled", true)
		_motas(Vector2(p.x, p.y), p.ancho)
		var tw := cuerpo.create_tween()
		for i in 6:
			tw.tween_property(cuerpo, "modulate:a", 0.25 if i % 2 == 0 else 1.0, DURACION_PARPADEO / 6.0)
		tw.tween_callback(cuerpo.queue_free)

func _crear(x: float, y: float, ancho: float) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = "Plataforma"
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	cuerpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cuerpo.global_position = Vector2(x, 0.0)
	add_child(cuerpo)
	cuerpo.global_position = Vector2(x, 0.0)
	var col := CollisionShape2D.new()
	col.name = "Colision"
	var forma := RectangleShape2D.new()
	forma.size = Vector2(ancho, GROSOR)
	col.shape = forma
	col.position = Vector2(0.0, y + GROSOR * 0.5)
	col.one_way_collision = true
	col.one_way_collision_margin = 8.0
	col.disabled = true
	cuerpo.add_child(col)

	var alto_tallo := -y - (ALTO_REPISA - FILA_SUPERFICIE - 1.0)
	var tallo := Sprite2D.new()
	tallo.name = "Tallo"
	tallo.texture = TEX_TALLO
	tallo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tallo.centered = false
	tallo.region_enabled = true
	tallo.region_rect = Rect2(0, 0, 6, 0)
	tallo.position = Vector2(-3.0, _suelo_y)
	cuerpo.add_child(tallo)

	var hoja := Sprite2D.new()
	hoja.name = "Hoja"
	hoja.texture = TEX_REPISA
	hoja.centered = false
	hoja.region_enabled = true
	hoja.position = Vector2(-ancho * 0.5, y - FILA_SUPERFICIE)
	hoja.visible = false
	# la hoja de 56 px se recorta (centrada) al ancho de cada repisa
	var recorte := (56.0 - ancho) * 0.5
	var marco := func(f: int) -> void:
		hoja.region_rect = Rect2(56.0 * f + recorte, 0.0, ancho, ALTO_REPISA)
	marco.call(0)
	cuerpo.add_child(hoja)

	var datos := {"cuerpo": cuerpo, "x": x, "y": y, "ancho": ancho, "activa": false}
	_plats.append(datos)

	var tw := cuerpo.create_tween()
	tw.tween_method(func(t: float) -> void:
		var h := roundf(alto_tallo * t)   # crece de a píxel entero
		tallo.region_rect = Rect2(0, 0, 6, h)
		tallo.position = Vector2(-3.0, _suelo_y - h), 0.0, 1.0, DURACION_BROTE)
	tw.tween_callback(func() -> void: hoja.visible = true)
	for f in 3:
		tw.tween_callback(marco.bind(f))
		tw.tween_interval(0.09)
	tw.tween_callback(func() -> void:
		datos.activa = true
		col.set_deferred("disabled", false))

func _motas(pos: Vector2, ancho: float) -> void:
	var m := CPUParticles2D.new()
	m.texture = TEX_POLEN
	m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	m.amount = 8
	m.lifetime = 0.8
	m.one_shot = true
	m.explosiveness = 0.9
	m.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	m.emission_rect_extents = Vector2(ancho * 0.45, 2.0)
	m.direction = Vector2(0, -1)
	m.spread = 60.0
	m.initial_velocity_min = 14.0
	m.initial_velocity_max = 34.0
	m.gravity = Vector2(0, 10)
	m.scale_amount_min = 1.0
	m.scale_amount_max = 1.0
	m.color_ramp = null
	m.global_position = pos
	add_child(m)
	m.emitting = true
	get_tree().create_timer(1.2).timeout.connect(m.queue_free)
