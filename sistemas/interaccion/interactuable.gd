class_name Interactuable
extends "res://sistemas/dialogue_system/scripts/dialogue_trigger.gd"
## Objeto/NPC interactuable: icono «E», botón táctil en el HUD, diálogo opcional y señal.

signal interactuado(id: String)

@export var id := ""
@export var habilitado := true : set = set_habilitado
@export var offset_icono := Vector2(0, -90)

var _icono: Label

func _init() -> void:
	interaction_key = "interactuar"

func _ready() -> void:
	super._ready()
	# El jugador (vespera.tscn) está en la capa 2.
	collision_mask |= 2
	_icono = Label.new()
	_icono.text = "E"
	_icono.visible = false
	_icono.z_index = 100
	_icono.add_theme_font_size_override("font_size", 16)
	_icono.add_theme_color_override("font_outline_color", Color("#2A1B4A"))
	_icono.add_theme_constant_override("outline_size", 5)
	_icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icono.position = offset_icono - Vector2(5, 10)
	add_child(_icono)

func _process(_d: float) -> void:
	if _icono and _icono.visible:
		_icono.position.y = offset_icono.y - 10.0 + sin(Time.get_ticks_msec() / 250.0) * 4.0

func _input(event: InputEvent) -> void:
	if _player_in_range and habilitado and event.is_action_pressed(interaction_key):
		interactuar()

func set_habilitado(v: bool) -> void:
	habilitado = v
	if not v:
		_salir()
	elif _player_in_range:
		_entrar()

## Llamado por la tecla, el botón táctil o por código.
func interactuar() -> void:
	if not habilitado or DialogueManager.is_active:
		return
	if one_shot and _already_triggered:
		return
	Audio.sfx("interactuar", -3.0)
	if not dialogue_path.is_empty():
		trigger_dialogue()
	else:
		_already_triggered = true
	interactuado.emit(id)

func _on_body_entered(body: Node2D) -> void:
	super._on_body_entered(body)
	if _player_in_range and habilitado:
		_entrar()

func _on_body_exited(body: Node2D) -> void:
	super._on_body_exited(body)
	if not _player_in_range:
		_salir()

func _entrar() -> void:
	if _icono:
		_icono.visible = true
	Hud.mostrar_boton_interactuar(self)

func _salir() -> void:
	if _icono:
		_icono.visible = false
	Hud.ocultar_boton_interactuar()

func _exit_tree() -> void:
	if _player_in_range and is_instance_valid(Hud):
		Hud.ocultar_boton_interactuar()
