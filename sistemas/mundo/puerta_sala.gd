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
	_visual.polygon = PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	_visual.z_index = 5
	add_child(_visual)
	_actualizar_visual()
	body_entered.connect(_on_body_entered)

func set_habilitada(v: bool) -> void:
	habilitada = v
	_actualizar_visual()

func _actualizar_visual() -> void:
	if _visual == null:
		return
	var c := Color(0.55, 0.35, 0.95) if habilitada else Color(0.5, 0.5, 0.5)
	var arriba := Color(c.r, c.g, c.b, 0.0)
	var abajo := Color(c.r, c.g, c.b, 0.35)
	_visual.vertex_colors = PackedColorArray([arriba, arriba, abajo, abajo])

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
	SceneManager.change_scene(Mundo.ruta_de(sala_destino), spawn_destino)
