class_name PersonajeMecanicas
extends RefCounted
## Registro y control de los componentes de mecánicas (dash, ataque, habilidades).

const MecanicaDashScript = preload("res://personajes/base/componentes/mecanica_dash.gd")
const MecanicaAtaqueScript = preload("res://personajes/base/componentes/mecanica_ataque.gd")
const MecanicaHabilidadScript = preload("res://personajes/base/componentes/mecanica_habilidad.gd")

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


## Registra nodos componentes existentes o crea los base por defecto si no hay ninguno.
func inicializar() -> void:
	p.componentes_mecanicas.clear()
	var contenedor := p.get_node_or_null("Componentes")
	var nodos := contenedor.get_children() if contenedor else p.get_children()
	for child in nodos:
		if child is MecanicaBase:
			p.componentes_mecanicas.append(child)
	if p.componentes_mecanicas.is_empty():
		_crear_por_defecto()


func _agregar(contenedor: Node, comp: MecanicaBase, nombre: String, accion: String, anim: String) -> MecanicaBase:
	comp.name = nombre
	comp.action_name = accion
	if "anim_name" in comp:
		comp.set("anim_name", anim)
	contenedor.add_child(comp)
	p.componentes_mecanicas.append(comp)
	return comp


func _crear_por_defecto() -> void:
	var contenedor := Node.new()
	contenedor.name = "Componentes"
	p.add_child(contenedor)
	var dash := MecanicaDashScript.new()
	dash.dash_speed = p.dash_speed
	dash.dash_duration = p.dash_duration
	_agregar(contenedor, dash, "MecanicaDash", "dash", "dash")
	_agregar(contenedor, MecanicaAtaqueScript.new(), "MecanicaAtaque", "ataque_basico", "ataquebasico1")
	_agregar(contenedor, MecanicaHabilidadScript.new(), "MecanicaHabilidad1", "habilidad_1", "habilidad1")
	var ult := MecanicaHabilidadScript.new()
	ult.anim_fallbacks = ["habilidad_definitiva", "ult", "habilidad2"]
	_agregar(contenedor, ult, "MecanicaDefinitiva", "habilidad_definitiva", "definitiva")


## Cierra cualquier mecánica activa para que no quede a medias.
func cancelar_todas() -> void:
	for comp in p.componentes_mecanicas:
		if not is_instance_valid(comp) or not comp.esta_activa():
			continue
		if comp.has_method("finalizar_dash"):
			comp.call("finalizar_dash")
		elif comp.has_method("finalizar_ataque"):
			comp.set("combo_buffered", false)
			comp.call("finalizar_ataque")
		elif comp.has_method("finalizar_habilidad"):
			comp.call("finalizar_habilidad")


func buscar_por_tipo(tipo: Variant) -> MecanicaBase:
	for comp in p.componentes_mecanicas:
		if is_instance_of(comp, tipo):
			return comp
	return null


func lanzar_habilidad(accion: String, nombre_nodo: String = "") -> void:
	for comp in p.componentes_mecanicas:
		if comp is MecanicaHabilidad and (comp.action_name == accion or comp.name == nombre_nodo):
			comp.ejecutar_mecanica()
			return

