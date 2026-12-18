class_name GuardianVelo
extends Node2D
## Jefe final del Cap. 1: fase 1 Supervivencia -> fase 2 Debilitamiento (3 puntos) -> fase 3 Convergencia.
## Uso (director): jefe.configurar(jugador, puntos_corriente, izq_x, der_x); jefe.iniciar(); esperar `derrotado`.
## El nodo debe estar sobre el suelo (origen = pies). La lógica vive en los módulos de guardian_velo/.

signal fase_cambiada(n: int)
signal derrotado
signal convergencia_lista ## justo antes de la secuencia final

@export var vida_por_punto := 60.0
@export var esperar_dialogo_final := true ## si es true espera a que alguien llame continuar_final()
@export var nombre_jefe := "Guardián del Velo"
@export var dano_onda := 12.0
@export var dano_fragmento := 12.0
@export var dano_barrido := 14.0
@export var dano_orbe := 12.0
@export var escala_jefe := 0.185 ## alto del jefe ≈ 130 px (lo mismo que el hurtbox)

@onready var _cuerpo: Node2D = $Cuerpo
@onready var _aura: Sprite2D = $Cuerpo/Aura
@onready var _capa2: Sprite2D = $Cuerpo/CapaFondo2
@onready var _capa1: Sprite2D = $Cuerpo/CapaFondo1
@onready var _nucleo: Sprite2D = $Cuerpo/Nucleo
@onready var _astillas: Node2D = $Cuerpo/Astillas
@onready var _runas1: GPUParticles2D = $Runas1
@onready var _runas2: GPUParticles2D = $Runas2
@onready var _lluvia: GPUParticles2D = $Lluvia
@onready var _overlay: Node2D = $Overlay
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _puntos: Node2D = $Puntos
@onready var _ataques: Node2D = $Ataques
@onready var _sprite: AnimatedSprite2D = get_node_or_null("Cuerpo/AnimatedSprite2D")

var jugador: PersonajeBase
var puntos_corriente: Array[Vector2] = []
var arena_izq := -300.0
var arena_der := 300.0
var fase := 0
var activo := false
var _suelo_y := 0.0
var _gen := 0
var _lado := -1.0 ## hacia dónde está el jugador (-1 izq)
var _lado_suave := -1.0
var _vivos: Array[PuntoVulnerable] = []
var _vida_total := 0.0
var _mats: Array[ShaderMaterial] = []
var _barrera := 0.0 ## 0..1 progreso de la barrera
var _energia := 0.0
var _desintegrando := false
var _forma := 1 ## 1 = con guadaña, 2 = magia (tras perder la fase 1)
var _aura_k := 1.0 ## multiplica la opacidad del aura (la entrada la enciende de 0 a 1)

# Módulos de lógica (RefCounted, ver guardian_velo/ en esta carpeta)
var anim := VeloAnim.new(self)
var proceso := VeloProceso.new(self)
var efectos := VeloEfectos.new(self)
var entrada_cine := VeloEntrada.new(self)
var fases := VeloFases.new(self)
var ataques := VeloAtaques.new(self)


func _ready() -> void:
	proceso.preparar()
	_hurtbox.area_entered.connect(efectos.on_hurtbox)


func _process(delta: float) -> void:
	proceso.procesar(delta)


func configurar(p_jugador: PersonajeBase, p_puntos_corriente: Array[Vector2], p_arena_izq_x: float, p_arena_der_x: float) -> void:
	jugador = p_jugador
	puntos_corriente = p_puntos_corriente.duplicate()
	arena_izq = p_arena_izq_x
	arena_der = p_arena_der_x
	_suelo_y = global_position.y
	if jugador and not jugador.personaje_murio.is_connected(fases.jugador_murio):
		jugador.personaje_murio.connect(fases.jugador_murio)


func iniciar() -> void:
	if activo:
		return
	activo = true
	await fases.iniciar()


## Entrada cinemática (pilar de luz, aterrizaje y desafío). `corta` para reintentos.
func entrada(cam_jugador: Camera2D, corta := false) -> void:
	await entrada_cine.entrada(cam_jugador, corta)


## El director llama esto tras su diálogo c1_e5_convergencia (si esperar_dialogo_final).
func continuar_final() -> void:
	fases.convergencia.continuar()


func _on_ingrediente(id: String, total: int) -> void:
	fases.fase3.on_ingrediente(id, total)
