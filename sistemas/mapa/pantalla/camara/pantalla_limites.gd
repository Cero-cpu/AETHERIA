class_name PantallaLimites
extends RefCounted
## Caja (coordenadas de mapa) que abarca las salas visitadas y las vecinas conectadas por sus puertas.


static func calcular() -> Rect2:
	var caja := Rect2()
	var hay := false
	var ids := {}
	for s in Mundo.visitadas:
		ids[s] = true
	for pu in DatosMapa.cargar().get("puertas", []):
		if Mundo.visitadas.has(pu.sala):
			ids[pu.hacia] = true
	for s in ids:
		if DatosMapa.salas().has(s):
			var r := DatosMapa.rect_mapa(s)
			caja = r if not hay else caja.merge(r)
			hay = true
	if not hay:
		caja = Rect2(-500, -300, 1000, 600)
	return caja
