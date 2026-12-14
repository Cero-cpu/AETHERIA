class_name AutomataNpc
extends Node2D
## Autómata de Lumenar: NPC fijo con el que se puede hablar. Cada vez que se le habla dice el
## siguiente diálogo de `dialogos` (al llegar al último vuelve al primero). Se queda mirando al jugador.
## Mantiene el grupo "automatas" y detener() para la escena del estruendo de la sala 4.

const HOJA := "res://assets/cap1/lumenar/automata_idle.png"
const FRAMES := 8
const TAM := 64

@export var dialogos: Array[String] = []
@export var altura_mundo := 38.0   # el sprite mide 64 px; Vespera ≈ 39 px
@export var mira_derecha := false

var _sprite: AnimatedSprite2D
var _interactuable: Interactuable
var _indice := 0
var _detenido := false
var _t := 0.0
var _jugador: Node2D

func _ready() -> void:
	add_to_group("automatas")
	_sprite = $AnimatedSprite2D
	_interactuable = $Interactuable
	_construir_animacion()
	if not dialogos.is_empty():
		_interactuable.dialogue_path = dialogos[0]
	_interactuable.about_to_trigger.connect(_al_hablar)

func _construir_animacion() -> void:
	var hoja: Texture2D = load(HOJA)
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 8.0)
	frames.set_animation_loop("idle", true)
	for i in FRAMES:
		var at := AtlasTexture.new()
		at.atlas = hoja
		at.region = Rect2(i * TAM, 0, TAM, TAM)
		frames.add_frame("idle", at)
	if frames.has_animation("default"):
		frames.remove_animation("default")
	_sprite.sprite_frames = frames
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s := altura_mundo / float(TAM)
	_sprite.scale = Vector2(s, s)
	_sprite.offset = Vector2(0, -TAM / 2.0)   # origen = pies
	_sprite.flip_h = not mira_derecha
	_sprite.play("idle")

func _al_hablar(_trigger: Area2D) -> void:
	# el diálogo actual ya está en dialogue_path; se prepara el siguiente para la próxima vez
	_avanzar.call_deferred()

func _avanzar() -> void:
	if dialogos.is_empty():
		return
	_indice = (_indice + 1) % dialogos.size()
	_interactuable.dialogue_path = dialogos[_indice]

func detener() -> void:
	_detenido = true

func _process(delta: float) -> void:
	_t += delta
	if _detenido:
		_sprite.position.x = sin(_t * 60.0) * 0.4   # tiembla
		return
	if _jugador == null or not is_instance_valid(_jugador):
		_jugador = get_tree().get_first_node_in_group("player") as Node2D
	if _jugador and absf(_jugador.global_position.x - global_position.x) < 180.0:
		_sprite.flip_h = _jugador.global_position.x < global_position.x
