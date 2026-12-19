class_name PlazaEpilogo
extends PlazaModulo
## Escena 6: epílogo con el habitante y Kaelen, y paso a c1_fin.


func correr() -> void:
	d.cine(true)
	await d.dialogo(PlazaConfig.D + "c1_e5_tras_jefe.json")   # evento e5_marca_muneca
	if not vivo():
		return
	await d.util.fundido(1.0, 0.8)
	d.estados.apagar_energia(false)
	d.jugador.global_position = Vector2(860, -2)
	d.jugador.velocity = Vector2.ZERO
	var cam := d.util.camara()
	if cam:
		cam.reset_smoothing()
	d.civiles.vuelven()
	d.habitante.global_position.x = 780.0
	await d.util.fundido(0.0, 0.8)
	await d.esperar(1.0)
	await d.dialogo(PlazaConfig.D + "c1_e6_habitante.json")
	if not vivo():
		return
	await _kaelen()
	if not vivo():
		return
	if d.pedir_primer_plano:
		await d.primer_plano.mostrar()
	await d.util.fundido(1.0, 1.2)
	if vivo():
		d.marcar("epilogo")
		d.completar()
		SceneManager.change_scene(PlazaConfig.SIGUIENTE, "")   # c1_fin no tiene SpawnPoint


## Kaelen entra por la derecha y habla con Vespera.
func _kaelen() -> void:
	var k := (load(PlazaConfig.RUTA_KAELEN) as PackedScene).instantiate()
	d.kaelen = k
	k.scale = Vector2(1.0, 1.0)
	d.add_child(k)
	k.global_position = Vector2(1330, 0)
	k.z_index = 4
	await k.caminar_a(1140.0, 2.2).finished
	await d.caminar_hasta(d.jugador.global_position.x + 8.0)   # Vespera se gira hacia ella
	await d.dialogo(PlazaConfig.D + "c1_e6_kaelen.json")   # e6_kaelen_avanza, e6_primer_plano_puno
