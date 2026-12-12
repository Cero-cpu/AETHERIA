class_name Persistente
extends Node
## Hijo genérico para enemigos sueltos: si ya murió no reaparece (salvo reaparece = true).
## Hecho guardado: "<sala>/enemigo/<ruta del padre>".

@export var reaparece := false

var _sala := ""
var _clave := ""

func _ready() -> void:
	var raiz := owner if owner != null else get_tree().current_scene
	var padre := get_parent()
	if raiz == null or padre == null or reaparece:
		return
	_sala = Mundo.id_de_escena(raiz)
	if not Mundo.existe(_sala):
		return
	_clave = "enemigo/" + str(raiz.get_path_to(padre))
	if EstadoJuego.hecho(_sala, _clave):
		padre.queue_free()
		return
	if padre.has_signal("enemigo_muerto"):
		padre.connect("enemigo_muerto", _on_muerto)

func _on_muerto(_a = null, _b = null) -> void:
	if _clave != "":
		EstadoJuego.marcar_hecho(_sala, _clave)
