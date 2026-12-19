class_name DirectorE5Plaza
extends DirectorEscena
## Escenas 5 y 6 del Capítulo 1: plaza de Lumenar (Despojados, Guardián del Velo, epílogo con Kaelen).
## La lógica vive en los módulos de plaza/{nucleo,suelo,despojados,jefe,epilogo}.

# estado compartido con los módulos
var plataformas: PlataformasLuz = null   ## repisas de luz natural de la pelea (fijas, por fase)
var velo: ColorRect       # fundido a negro propio
var kaelen: Node2D
var pedir_primer_plano := false
var muros: Array[StaticBody2D] = []

var util := PlazaUtil.new(self)
var guion := PlazaGuion.new(self)
var estados := PlazaEstados.new(self)
var eventos := PlazaEventos.new(self)
var suelo := PlazaSuelo.new(self)
var arena := PlazaArena.new(self)
var civiles := PlazaCiviles.new(self)
var despojados := PlazaDespojados.new(self)
var jefe := PlazaJefe.new(self)
var emerge := PlazaEmerge.new(self)
var epilogo := PlazaEpilogo.new(self)
var primer_plano := PlazaPrimerPlano.new(self)
var brillo := PlazaBrillo.new(self)


# los usan también las pruebas
var _guardian: Node = null
var _casa := {}            # Civil -> x de origen

@onready var barrera: ColorRect = %Barrera
@onready var chispas: CPUParticles2D = %ChispasBarrera
@onready var oleada: OleadaEnemigos = %OleadaDespojados
@onready var pos_jefe: Marker2D = %PosJefe
@onready var arena_izq: Marker2D = %ArenaIzq
@onready var arena_der: Marker2D = %ArenaDer
@onready var puntos_corriente: Node2D = %PuntosCorriente
@onready var grieta: Node2D = %Grieta
@onready var habitante: Node2D = %Habitante

func _ready() -> void:
	util.crear_velo()
	for c in get_tree().get_nodes_in_group("civiles"):
		_casa[c] = c.global_position.x
	suelo.adoquinar()
	suelo.muros_de_borde()
	await super._ready()


func audio_escena() -> Dictionary:
	return {"musica": "plaza", "ambiente": ["viento"]}


func secuencia() -> void:
	await guion.secuencia()


func _on_evento(id: String) -> void:
	eventos.on_evento(id)
