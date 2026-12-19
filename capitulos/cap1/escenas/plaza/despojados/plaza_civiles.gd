class_name PlazaCiviles
extends PlazaModulo
## Civiles de la plaza: huyen cuando cae la barrera y vuelven en el epílogo.


func destino_huida(c: Node2D) -> float:
	return PlazaConfig.X_HUIDA_IZQ if c.global_position.x < 950.0 else PlazaConfig.X_HUIDA_DER


func huyen() -> void:
	for c in d._casa:
		d.get_tree().create_timer(randf_range(0.0, 0.6)).timeout.connect(_huir_civil.bind(c, destino_huida(c)))


func vuelven() -> void:
	for c in d._casa:
		c.visible = true
		d.get_tree().create_timer(randf_range(0.0, 0.8)).timeout.connect(c.volver.bind(d._casa[c]))


func _huir_civil(c: Node2D, x: float) -> void:
	if not is_instance_valid(c):
		return
	c.huir(x)
	c.llego.connect(c.hide, CONNECT_ONE_SHOT)
