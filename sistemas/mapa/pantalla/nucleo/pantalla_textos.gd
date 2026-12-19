class_name PantallaTextos
extends PantallaModulo
## Textos de la cabecera y del pie: zona, sala y progreso de exploración.


func actualizar() -> void:
	var z := DatosMapa.zona_de(Mundo.sala_actual)
	p.lbl_zona.text = String(z.get("nombre", "Mapa")).to_upper()
	p.lbl_sala.text = Mundo.nombre_sala(Mundo.sala_actual) if Mundo.sala_actual != "" else ""
	p.lbl_progreso.text = _resumen()


## «Salas 3/5 · Guardados 2/6 · Umbravia 3/3 · Lumenar 0/2»
func _resumen() -> String:
	var partes: Array[String] = []
	partes.append("Salas %d/%d" % [_contar_visitadas(DatosMapa.salas().keys()), DatosMapa.salas().size()])
	partes.append("Guardados %d/%d" % [Mundo.checkpoints_activados.size(), DatosMapa.cargar().get("checkpoints", []).size()])
	for z in DatosMapa.zonas():
		partes.append("%s %d/%d" % [z.nombre, _contar_visitadas(z.salas), z.salas.size()])
	return "  ·  ".join(partes)


func _contar_visitadas(ids: Array) -> int:
	var n := 0
	for id in ids:
		if Mundo.visitadas.has(id):
			n += 1
	return n
