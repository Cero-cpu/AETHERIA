class_name VeloFase3
extends VeloModulo
## Fase 3 (Convergencia Etérea): transformación, 4 corrientes mágicas a recoger y barrera.

var corrientes_base := 0
var corrientes := 0
var final_listo := false


func iniciar() -> void:
	j.fases.entrar_fase(3)
	var g := j._gen
	Hud.ocultar_jefe()
	Hud.ocultar_indicacion()
	await j.fases.transformacion.transformar(g)
	if not valido(g): return
	Hud.mostrar_objetivo("Recoge las 4 luces de Lumenar")
	j._energia = 1.2
	corrientes_base = int(EstadoJuego.ingredientes.get("corriente", 0))
	corrientes = 0
	Hud.mostrar_carga_convergencia(0, 4)
	if not EstadoJuego.ingredientes_cambiados.is_connected(j._on_ingrediente):
		EstadoJuego.ingredientes_cambiados.connect(j._on_ingrediente)
	_crear_corrientes()
	await j.ataques.bucle(g, 1.3)


func _crear_corrientes() -> void:
	var pos: Array[Vector2] = j.puntos_corriente.duplicate()
	var defecto := [Vector2(-170, -20), Vector2(-90, -105), Vector2(-250, -85), Vector2(-40, -25)]
	var i := 0
	while pos.size() < 4:
		pos.append(Vector2(j.global_position.x, j._suelo_y) + defecto[i % defecto.size()])
		i += 1
	for k in 4:
		var c: IngredientePickup = VeloConst.ESC_CORRIENTE.instantiate()
		c.add_to_group("corrientes_jefe")
		j.get_parent().add_child(c)
		c.global_position = pos[k]
		c.scale = Vector2.ZERO
		j.create_tween().tween_property(c, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_delay(0.15 * k)


func on_ingrediente(id: String, total: int) -> void:
	if id != "corriente" or j.fase != 3 or final_listo:
		return
	corrientes = clampi(total - corrientes_base, 0, 4)
	j._barrera = corrientes / 4.0
	Hud.mostrar_carga_convergencia(corrientes, 4)
	j.efectos.flash(0.35)
	if j._sprite and j._sprite.animation == &"idle2":
		j.anim.animar("golpe2")   # cada luz de Lumenar la hiere
	if corrientes >= 4:
		final_listo = true
		j._gen += 1 # detiene el bucle de ataques
		j.fases.convergencia.completa()
