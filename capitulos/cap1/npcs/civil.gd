class_name Civil
extends Node2D
## NPC civil sin daño con animaciones idle/correr construidas desde las hojas de assets_externos/cap1/personajes.

const RUTA := "res://assets_externos/cap1/personajes/"
## tipo: [prefijo, frames_idle, frames_correr, ancho, alto]
const TIPOS := {
	"aldeana": ["aldeana", 7, 6, 111, 138],
	"aldeano_sombrero": ["aldeano_sombrero", 4, 6, 117, 156],
	"anciano": ["anciano", 8, 12, 102, 126],
	"comerciante": ["comerciante_barbudo", 5, 6, 120, 141],
}

signal llego

@export_enum("aldeana", "aldeano_sombrero", "anciano", "comerciante") var tipo := "aldeana"
## Altura objetivo en mundo (px); proporcionada a Vespera.
@export var altura_mundo := 40.0
@export var velocidad := 150.0
@export var mira_derecha := true

var sprite: AnimatedSprite2D
var _tween: Tween

func _ready() -> void:
	add_to_group("civiles")
	sprite = get_node_or_null("AnimatedSprite2D")
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.name = "AnimatedSprite2D"
		add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = _crear_frames()
	var d: Array = TIPOS[tipo]
	var s := altura_mundo / float(d[4])
	sprite.scale = Vector2(s, s)
	sprite.offset = Vector2(0, -d[4] / 2.0)  # origen del nodo = pies
	sprite.flip_h = not mira_derecha
	sprite.play("idle")

func _crear_frames() -> SpriteFrames:
	var d: Array = TIPOS[tipo]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for par in [["idle", d[1], 8.0], ["correr", d[2], 12.0]]:
		var tex: Texture2D = load(RUTA + "%s_%s.png" % [d[0], par[0]])
		sf.add_animation(par[0])
		sf.set_animation_speed(par[0], par[2])
		sf.set_animation_loop(par[0], true)
		for i in par[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * d[3], 0, d[3], d[4])
			sf.add_frame(par[0], at)
	return sf

func huir(hacia_x: float) -> void:
	_ir(hacia_x)

func volver(a_x: float) -> void:
	_ir(a_x)

func _ir(x: float) -> void:
	if _tween:
		_tween.kill()
	var dx := x - global_position.x
	if absf(dx) < 2.0:
		sprite.play("idle")
		return
	sprite.flip_h = (dx < 0.0) == mira_derecha
	sprite.play("correr")
	_tween = create_tween()
	_tween.tween_property(self, "global_position:x", x, absf(dx) / velocidad)
	_tween.tween_callback(func():
		sprite.play("idle")
		llego.emit())
