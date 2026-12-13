class_name SelloAstral
extends Node2D

# ==========================================================
# SELLO ASTRAL DE VESPERA
# Zona mágica en el suelo: cada `intervalo_stun` aturde a los enemigos dentro
# del radio y dibuja cadenas de energía (Line2D) hacia cada atrapado.
# ==========================================================

const ESCENA := "res://personajes/reinos/lumenar/vespera/sello_astral.tscn"

@export var radio: float = 40.0
@export var duracion: float = 3.0
@export var intervalo_stun: float = 0.25
@export var duracion_stun: float = 0.4
## Altura del centro del círculo sobre el punto de invocación (px hacia arriba). <0 = apoyado en el suelo (radio × 0.55).
@export var elevacion: float = -1.0

const COL_VIOLETA := Color(0.62, 0.38, 0.95)
const COL_LAVANDA := Color(0.82, 0.72, 1.0)
const COL_OSCURO := Color(0.2, 0.08, 0.4)

var _t: float = 0.0
var _acum: float = 0.0
var _cadenas: Dictionary = {} # enemigo -> Line2D
var _escala_apar: float = 0.0
var _alfa: float = 1.0

## Crea un sello en `posicion` (global). Si `al_suelo`, proyecta un raycast hacia abajo.
## Útil para directores (evento e5_sello_cadenas). Devuelve el sello.
static func invocar_en(posicion: Vector2, al_suelo: bool = false, duracion_s: float = 3.0) -> SelloAstral:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return null
	var sello: SelloAstral = (load(ESCENA) as PackedScene).instantiate()
	sello.duracion = duracion_s
	tree.current_scene.add_child(sello)
	var pos := posicion
	if al_suelo:
		pos = proyectar_al_suelo(sello.get_world_2d(), posicion)
	sello.global_position = pos
	return sello

## Raycast hacia abajo (hasta 300 px) contra el mundo (capa 1); si no hay suelo devuelve `desde`.
static func proyectar_al_suelo(mundo: World2D, desde: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(desde, desde + Vector2(0, 300), 1)
	var hit := mundo.direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else desde

func _ready() -> void:
	Audio.sfx("sello_astral")
	var tw := create_tween()
	tw.tween_property(self, "_escala_apar", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_aplicar_stun()

func _process(delta: float) -> void:
	_t += delta
	_acum += delta
	if _t >= duracion:
		queue_free()
		return
	_alfa = clampf((duracion - _t) / 0.5, 0.0, 1.0)
	if _acum >= intervalo_stun:
		_acum -= intervalo_stun
		_aplicar_stun()
	_actualizar_cadenas()
	queue_redraw()

func _centro() -> Vector2:
	return Vector2(0, -(elevacion if elevacion >= 0.0 else radio * 0.55))

func _aplicar_stun() -> void:
	var dentro: Array = []
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if (global_position + _centro()).distance_to(e.global_position) <= radio:
			dentro.append(e)
			if e.has_method("aplicar_stun"):
				e.aplicar_stun(duracion_stun)
	# cadenas: crear/retirar
	for e in _cadenas.keys():
		if not is_instance_valid(e) or e not in dentro:
			if is_instance_valid(_cadenas[e]):
				_cadenas[e].queue_free()
			_cadenas.erase(e)
	for e in dentro:
		if not _cadenas.has(e):
			var l := Line2D.new()
			l.width = 1.0
			l.default_color = COL_LAVANDA
			l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(l)
			_cadenas[e] = l

func _actualizar_cadenas() -> void:
	for e in _cadenas.keys():
		if not is_instance_valid(e):
			continue
		var l: Line2D = _cadenas[e]
		var origen := _centro()
		var destino: Vector2 = to_local(e.global_position) - origen
		var pts := PackedVector2Array()
		var n := 8
		for i in n + 1:
			var f := float(i) / n
			var p := origen + destino * f
			if i > 0 and i < n:
				var perp := destino.orthogonal().normalized()
				p += perp * sin(_t * 30.0 + i * 1.7) * 1.5
			pts.append(p)
		l.points = pts
		l.modulate.a = _alfa

func _draw() -> void:
	var r := radio * _escala_apar
	if r < 1.0:
		return
	var a := _alfa
	# Círculo mágico de frente a la cámara (2D puro, sin perspectiva), apoyado en el suelo
	draw_set_transform(_centro(), 0.0, Vector2.ONE)
	PixelDibujo.disco(self, Vector2.ZERO, r, Color(COL_OSCURO, 0.35 * a))
	_anillo(r, COL_VIOLETA, a, 1.5)
	_anillo(r * 0.72, COL_LAVANDA, a * 0.9, 1.0)
	_anillo(r * 0.3, COL_VIOLETA, a, 1.0)
	# Estrella de 6 puntas girando + runas en el anillo
	var giro := _t * 0.8
	for k in 2:
		var pts := PackedVector2Array()
		for i in 3:
			var ang := giro + k * PI / 3.0 + i * TAU / 3.0
			pts.append((Vector2.from_angle(ang) * r * 0.72))
		pts.append(pts[0])
		PixelDibujo.polilinea(self, pts, Color(COL_LAVANDA, a))
	for i in 8:
		var ang := -giro * 0.6 + i * TAU / 8.0
		var c := (Vector2.from_angle(ang) * r * 0.86)
		draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), Color(COL_LAVANDA, a))
		draw_rect(Rect2(c - Vector2(0.5, 0.5), Vector2(1, 1)), Color(COL_OSCURO, a))
	draw_set_transform(Vector2.ZERO)

func _anillo(r: float, col: Color, a: float, _ancho: float) -> void:
	PixelDibujo.anillo(self, Vector2.ZERO, r, Color(col, a))
