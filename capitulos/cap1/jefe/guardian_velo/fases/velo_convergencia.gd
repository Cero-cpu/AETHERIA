class_name VeloConvergencia
extends VeloModulo
## Convergencia Etérea: habilita la definitiva, espera a que Vespera la use y lanza la secuencia final.

signal continuar_sig

var continuar_pedido := false


## El director llama esto tras su diálogo c1_e5_convergencia (si esperar_dialogo_final).
func continuar() -> void:
	continuar_pedido = true
	continuar_sig.emit()


func completa() -> void:
	var lista: Array[String] = EstadoJuego.habilidades.duplicate()
	if not lista.is_empty() and not lista.has("habilidad_definitiva"):
		lista.append("habilidad_definitiva")
		EstadoJuego.set_habilidades(lista)
	elif lista.is_empty():
		EstadoJuego.set_habilidades(lista)
	Hud.completar_objetivo()
	Hud.mostrar_objetivo("¡Las 4 luces de Lumenar están listas! Libera la Convergencia")
	Hud.mostrar_indicacion("Pulsa I: Convergencia Etérea", "Pulsa ULT: Convergencia Etérea", "habilidad_definitiva")
	while vivo() and j.jugador and is_instance_valid(j.jugador):
		var accion: String = await j.jugador.accion_ejecutada
		if accion == "habilidad_definitiva":
			break
	if not vivo():
		return
	Hud.ocultar_indicacion()
	Hud.completar_objetivo()
	Hud.ocultar_carga_convergencia()
	await _levitar()
	if not vivo():
		return
	await j.get_tree().create_timer(0.9, false).timeout
	if not vivo():
		return
	j.convergencia_lista.emit()
	if j.esperar_dialogo_final and not continuar_pedido:
		await continuar_sig
	if vivo():
		await j.fases.cierre.secuencia_final()


## Vespera queda flotando en el aire con los brazos abiertos hasta que acabe la secuencia final.
func _levitar() -> void:
	var espera_t := 0.0
	while _jugador_ok() and not j.jugador.is_using_skill and espera_t < 0.5:
		await j.get_tree().physics_frame   # la habilidad arranca un instante después de la señal
		espera_t += j.get_physics_process_delta_time()
	while _jugador_ok() and j.jugador.is_using_skill:
		await j.get_tree().physics_frame
	if _jugador_ok():
		j.jugador.iniciar_levitacion(j.jugador.global_position.y)


func _jugador_ok() -> bool:
	return vivo() and j.jugador != null and is_instance_valid(j.jugador)
