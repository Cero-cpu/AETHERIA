class_name IngredientePickup
extends Area2D
## Ingrediente recogible: flota, es atraído por el jugador cercano y suma a EstadoJuego.

const NOMBRES := {
	"mandragora": "Raíz de mandrágora",
	"musgo_lunar": "Musgo lunar",
	"esencia_plateada": "Esencia plateada",
	"corriente": "Corriente",
}
const TEXTURAS := {
	"mandragora": "res://assets_externos/cap1/bosque/planta.png",
	"musgo_lunar": "res://assets_externos/cap1/bosque/hongo_luminoso.png",
	"esencia_plateada": "res://assets_externos/cap1/efectos/halo_violeta_64.png",
	"corriente": "res://assets_externos/cap1/efectos/halo_teal_64.png",
}
const ALTURA_MAX := 36.0

@export var id := "mandragora"
@export var cantidad := 1
@export var textura: Texture2D
@export var radio_iman := 60.0
@export var velocidad_iman := 260.0
## Apoya el ingrediente sobre el suelo que tenga debajo (hasta 48 uds). false = flota en el aire a propósito.
@export var apoyar_en_suelo := true

@onready var _sprite: Sprite2D = $Sprite2D
var _t := 0.0
var _base_y := 0.0
var _jugador: Node2D
var _recogido := false
var _clave := ""   # hecho persistente (solo si está colocado en una sala)

func _ready() -> void:
	if owner != null and Mundo.existe(Mundo.id_de_escena(owner)):
		_clave = "pickup/" + str(owner.get_path_to(self))
		if EstadoJuego.hecho(Mundo.id_de_escena(owner), _clave):
			queue_free()
			return
	if textura == null and TEXTURAS.has(id):
		textura = load(TEXTURAS[id])
	_sprite.texture = textura
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if textura:
		var s := ALTURA_MAX / float(maxi(textura.get_height(), 1))
		_sprite.scale = Vector2(s, s)
	if apoyar_en_suelo:
		_apoyar.call_deferred()
	_base_y = _sprite.position.y
	_t = randf() * TAU
	body_entered.connect(_on_body_entered)

func _apoyar() -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(0, 48), 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	if r:
		var mitad := ALTURA_MAX * 0.5
		global_position.y = r.position.y - mitad + 2.0
		_base_y = _sprite.position.y

func _physics_process(delta: float) -> void:
	_t += delta * 3.0
	_sprite.position.y = _base_y + sin(_t) * (2.0 if apoyar_en_suelo else 4.0)
	if _recogido:
		return
	if _jugador == null or not is_instance_valid(_jugador):
		_jugador = get_tree().get_first_node_in_group("player") as Node2D
	if _jugador and global_position.distance_to(_jugador.global_position) < radio_iman:
		global_position = global_position.move_toward(_jugador.global_position, velocidad_iman * delta)

func _on_body_entered(body: Node) -> void:
	if _recogido or not body.is_in_group("player"):
		return
	_recogido = true
	EstadoJuego.agregar_ingrediente(id, cantidad)
	if _clave != "" and owner != null:
		EstadoJuego.marcar_hecho(Mundo.id_de_escena(owner), _clave)
	_texto_flotante("+%d %s" % [cantidad, NOMBRES.get(id, id.capitalize())])
	Audio.sfx("recoger_ingrediente")
	Juice.vibrar(15)
	queue_free()

func _texto_flotante(txt: String) -> void:
	var raiz := get_tree().current_scene
	if raiz == null:
		return
	var l := Label.new()
	l.text = txt
	l.z_index = 100
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("#E4DAFF"))
	l.add_theme_color_override("font_outline_color", Color("#2A1B4A"))
	l.add_theme_constant_override("outline_size", 4)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	raiz.add_child(l)
	l.global_position = global_position + Vector2(-40, -50)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y - 40.0, 1.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)
