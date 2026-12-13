class_name PuertaSala
extends Area2D
## Puerta de vuelta entre salas, creada en ejecución desde los datos de Mundo.
## Al cruzarla cambia a `sala_destino` en el spawn `spawn_destino`.

@export var id := ""
@export var sala_destino := ""
@export var spawn_destino := "inicio"
## La pone DirectorEscena.bloquear_conexiones().
@export var habilitada := true : set = set_habilitada
## Clave completa en EstadoJuego.flags ("" = sin requisito).
@export var requiere_flag := ""

var _armada := false
var _usada := false
var _t := 0.0
## La luz de la puerta se ve como un borde raro: apagada por defecto.
@export var mostrar_luz := false
var _visual: Polygon2D
var _tam := Vector2(24, 160)

static func crear(pid: String, datos: Dictionary) -> PuertaSala:
	var p := PuertaSala.new()
	p.name = "Puerta_" + pid
	p.id = pid
	p.sala_destino = datos.get("hacia", "")
	p.spawn_destino = datos.get("spawn_destino", "inicio")
	p.requiere_flag = datos.get("requiere_flag", "")
	p.position = datos.get("pos", Vector2.ZERO)
	p._tam = datos.get("tam", Vector2(24, 160))
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = p._tam
	cs.shape = r
	p.add_child(cs)
	p.collision_layer = 0
	p.collision_mask = 0xFFFFFFFF
	return p

func _ready() -> void:
	add_to_group("puertas_sala")
	_visual = Polygon2D.new()
	var h := _tam * 0.5
	# Haz de luz suave: se desvanece hacia los lados y hacia arriba (nada de rectángulo duro)
	var xs := [-h.x, 0.0, h.x]
	var ys := [-h.y, 0.0, h.y]
	var pts := PackedVector2Array()
	for y in ys:
		for x in xs:
			pts.append(Vector2(x, y))
	_visual.polygon = pts
	_visual.polygons = [[0, 1, 4, 3], [1, 2, 5, 4], [3, 4, 7, 6], [4, 5, 8, 7]]
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_visual.material = mat
	_visual.z_index = 5
	add_child(_visual)
	_visual.visible = mostrar_luz
	_actualizar_visual()
	body_entered.connect(_on_body_entered)

func set_habilitada(v: bool) -> void:
	habilitada = v
	_actualizar_visual()

func _actualizar_visual() -> void:
	if _visual == null:
		return
	var c := Color(0.55, 0.35, 0.95) if habilitada else Color(0.5, 0.5, 0.5)
	var n := Color(c.r, c.g, c.b, 0.0)
	var m := Color(c.r, c.g, c.b, 0.07)
	var f := Color(c.r, c.g, c.b, 0.16)
	_visual.vertex_colors = PackedColorArray([n, n, n,  n, m, n,  n, f, n])

func _process(delta: float) -> void:
	if _visual != null and mostrar_luz:
		_visual.modulate.a = 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.002)

func _physics_process(delta: float) -> void:
	if _armada:
		return
	_t += delta
	if _t < 0.5:
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			return
	_armada = true

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if not _armada or _usada or not habilitada or sala_destino == "":
		return
	if requiere_flag != "" and not EstadoJuego.flags.get(requiere_flag, false):
		return
	if body.get("entrada_bloqueada") or body.get("is_dead") or SceneManager.cambiando:
		return
	_usada = true
	Audio.sfx("puerta_abrir")
	if body is CharacterBody2D:
		SceneManager.impulso_x = body.velocity.x
	SceneManager.change_scene(Mundo.ruta_de(sala_destino), spawn_destino, true)
