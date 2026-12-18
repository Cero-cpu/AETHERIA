class_name HudTactil
extends HudModulo
## Acceso a los botones táctiles de la escena: búsqueda, liberación de acciones, pausa y filtro por habilidades.


func es_movil() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func nodo_botones_moviles() -> Node:
	var esc := h.get_tree().current_scene
	if esc == null:
		return null
	return esc.find_child("SistemaBotonesMobiles", true, false)


func buscar_boton(accion: String) -> Control:
	var raiz := nodo_botones_moviles()
	if raiz == null:
		return null
	return _buscar_accion(raiz, accion)


func _buscar_accion(n: Node, accion: String) -> Control:
	for c in n.get_children():
		if c is Control and "action_name" in c and c.get("action_name") == accion:
			return c
		var r := _buscar_accion(c, accion)
		if r:
			return r
	return null


func liberar_acciones(n: Node) -> void:
	for c in n.get_children():
		if c.has_method("_release_button"):
			c.call("_release_button")
		elif c is Control and "action_name" in c and InputMap.has_action(str(c.get("action_name"))):
			Input.action_release(str(c.get("action_name")))
		liberar_acciones(c)
	for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		Input.action_release(a)


## Oculta/muestra los botones tactiles (p. ej. durante un dialogo). Devuelve true si los oculto ahora
## (para que quien llama sepa si debe restaurarlos); no toca nada si ya estaban ocultos (modo cine).
func pausar(pausar_botones: bool) -> bool:
	var botones := nodo_botones_moviles()
	if botones == null:
		return false
	if pausar_botones:
		if not botones.visible:
			return false
		liberar_acciones(botones)
		botones.visible = false
		return true
	botones.visible = true
	return false


func on_habilidades(permitidas: Array[String]) -> void:
	var raiz := nodo_botones_moviles()
	if raiz == null:
		return
	_ocultar_bloqueados(raiz, permitidas)


func _ocultar_bloqueados(n: Node, permitidas: Array[String]) -> void:
	for c in n.get_children():
		if c is Control and "action_name" in c:
			var a: String = c.get("action_name")
			# salto y movimiento siempre visibles; solo se filtran habilidades
			if a in ["ataque_basico", "dash", "habilidad_1", "habilidad_definitiva"]:
				c.visible = permitidas.is_empty() or permitidas.has(a)
		_ocultar_bloqueados(c, permitidas)
