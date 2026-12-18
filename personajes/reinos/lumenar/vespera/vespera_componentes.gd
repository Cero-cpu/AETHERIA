class_name VesperaComponentes
extends RefCounted
## Sustituye las mecánicas genéricas de PersonajeBase por las de Vespera.

const AtaqueScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_ataque_vespera.gd")
const DashScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_dash_vespera.gd")
const Habilidad1Script = preload("res://personajes/reinos/lumenar/vespera/mecanica_habilidad1_vespera.gd")
const DefinitivaScript = preload("res://personajes/reinos/lumenar/vespera/mecanica_definitiva_vespera.gd")
const NOMBRES_COMPONENTE := {
	AtaqueScript: "MecanicaAtaqueVespera",
	DashScript: "MecanicaDashVespera",
	Habilidad1Script: "MecanicaHabilidad1Vespera",
	DefinitivaScript: "MecanicaDefinitivaVespera",
}

var v: Vespera


func _init(dueno: Vespera) -> void:
	v = dueno


## Copia la configuración de cada mecánica genérica a la de Vespera.
func configurar() -> void:
	var contenedor: Node = v.get_node_or_null("Componentes")
	for i in range(v.componentes_mecanicas.size()):
		var comp = v.componentes_mecanicas[i]
		var guion := guion_para(comp)
		if guion == null or comp.get_script() == guion:
			continue
		var nuevo = guion.new()
		nuevo.name = NOMBRES_COMPONENTE[guion]
		nuevo.action_name = comp.action_name
		nuevo.anim_name = comp.anim_name
		if comp is MecanicaAtaque:
			nuevo.bloquear_movimiento = comp.bloquear_movimiento
		elif comp is MecanicaDash:
			nuevo.dash_speed = comp.dash_speed
			nuevo.dash_duration = comp.dash_duration
		comp.queue_free()
		(contenedor if contenedor else v).add_child(nuevo)
		v.componentes_mecanicas[i] = nuevo


## Qué script de Vespera sustituye a esta mecánica (null = se queda como está).
func guion_para(comp: Node) -> Script:
	if comp is MecanicaAtaque:
		return AtaqueScript
	if comp is MecanicaDash:
		return DashScript
	if comp is MecanicaHabilidad:
		if comp.action_name == "habilidad_1" or comp.anim_name == "habilidad1" or comp.name == "MecanicaHabilidad1":
			return Habilidad1Script
		if comp.action_name == "habilidad_definitiva" or comp.name == "MecanicaDefinitiva":
			return DefinitivaScript
	return null
