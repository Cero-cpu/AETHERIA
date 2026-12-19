class_name PlazaEventos
extends PlazaModulo
## Eventos "event" de los diálogos de la plaza.


func on_evento(id: String) -> void:
	match id:
		"e5_civiles_huyen":
			d.civiles.huyen()
		"e5_sello_cadenas":
			_sello_en_enemigo()
		"e5_emerge_guardian":
			d.emerge.emerger()
		"e5_marca_muneca":
			d.brillo.mostrar()
		"e6_kaelen_avanza":
			if d.kaelen:
				d.kaelen.caminar_a(d.kaelen.global_position.x - 36.0, 1.4)
		"e6_primer_plano_puno":
			d.pedir_primer_plano = true


func _sello_en_enemigo() -> void:
	var objetivo_e: Node2D = null
	for e in d.oleada.enemigos:
		if is_instance_valid(e):
			objetivo_e = e
			break
	if objetivo_e:
		SelloAstral.invocar_en(objetivo_e.global_position, true)
