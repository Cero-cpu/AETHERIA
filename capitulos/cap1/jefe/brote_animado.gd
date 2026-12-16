extends Node
## Anima la luz de Lumenar (hoja de 4 frames de 16x16) del pickup 'corriente' y lo deja a escala 1:1.
## Cuelga como hijo del IngredientePickup; el Sprite2D usa un AtlasTexture propio.

const FRAMES := 4
const TAM := 16
const FPS := 6.0

var _sprite: Sprite2D
var _atlas: AtlasTexture
var _t := 0.0

func _ready() -> void:
	_sprite = get_parent().get_node_or_null("Sprite2D") as Sprite2D
	_ajustar.call_deferred()

func _ajustar() -> void:
	if _sprite == null:
		set_process(false)
		return
	_sprite.scale = Vector2.ONE   # el pickup escala a 18 px; el pixel art va a 1:1
	var tex := _sprite.texture as AtlasTexture
	if tex != null:
		_atlas = tex.duplicate() as AtlasTexture
		_sprite.texture = _atlas

func _process(delta: float) -> void:
	if _atlas == null:
		return
	_t += delta
	var f := int(_t * FPS) % FRAMES
	_atlas.region = Rect2(f * TAM, 0, TAM, TAM)
