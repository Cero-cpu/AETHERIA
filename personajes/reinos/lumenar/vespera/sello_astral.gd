class_name SelloAstral
extends Node2D

# ==========================================================
# SELLO ASTRAL DE VESPERA
# Zona mágica en el suelo: cada `intervalo_stun` aturde a los enemigos dentro
# del radio y dibuja cadenas de energía (Line2D) hacia cada atrapado.
# ==========================================================

const ESCENA := "res://personajes/reinos/lumenar/vespera/sello_astral.tscn"
const COL_VIOLETA := Color(0.62, 0.38, 0.95)
const COL_LAVANDA := Color(0.82, 0.72, 1.0)
const COL_OSCURO := Color(0.2, 0.08, 0.4)

@export var radio: float = 40.0
@export var duracion: float = 3.0
@export var intervalo_stun: float = 0.25
@export var duracion_stun: float = 0.4
## Altura del centro del círculo sobre el punto de invocación (px hacia arriba). <0 = apoyado en el suelo (radio × 0.55).
@export var elevacion: float = -1.0

var _t: float = 0.0
var _acum: float = 0.0
var _cadenas: SelloAstralCadenas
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
	_cadenas = SelloAstralCadenas.new(self)
	Audio.sfx("sello_astral")
	var tw := create_tween()
	tw.tween_property(self, "_escala_apar", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cadenas.aplicar_stun()

func _process(delta: float) -> void:
	_t += delta
	_acum += delta
	if _t >= duracion:
		queue_free()
		return
	_alfa = clampf((duracion - _t) / 0.5, 0.0, 1.0)
	if _acum >= intervalo_stun:
		_acum -= intervalo_stun
		_cadenas.aplicar_stun()
	_cadenas.actualizar(_t, _alfa)
	queue_redraw()

func _centro() -> Vector2:
	return Vector2(0, -(elevacion if elevacion >= 0.0 else radio * 0.55))

func _draw() -> void:
	var r := radio * _escala_apar
	if r >= 1.0:
		SelloAstralDibujo.dibujar(self, r, _alfa, _t)
