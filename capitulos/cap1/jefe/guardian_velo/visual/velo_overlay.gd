class_name VeloOverlay
extends VeloModulo
## Dibujo de la capa Overlay: hilos de energía a los puntos vulnerables y arcos de la barrera de convergencia.


func dibujar() -> void:
	var ov: Node2D = j._overlay
	var t: float = j.proceso.t
	var c := Vector2(0, VeloConst.CENTRO_Y)
	for p in j._vivos:   # hilos de energía entre el centro y los puntos
		if is_instance_valid(p) and not p.muerto:
			var col := VeloConst.PLATA if p.expuesto else VeloConst.VIOLETA
			var pts := PackedVector2Array()
			for i in 9:
				var f := i / 8.0
				var base := c.lerp(p.position, f)
				var sacudida := sin(t * 18.0 + f * 9.0) * 3.0 * sin(f * PI)
				pts.append(base + Vector2(0, sacudida))
			PixelDibujo.polilinea(ov, pts, Color(col.r, col.g, col.b, 0.7))
	if j.fase >= 3:   # barrera de convergencia: 4 arcos que se encienden con cada corriente
		for i in 4:
			var lleno: bool = i < j.fases.fase3.corrientes
			var a0 := -PI * 0.5 + i * TAU / 4.0 + 0.12
			var lav := VeloConst.LAVANDA
			var vio := VeloConst.VIOLETA
			var col2 := Color(lav.r, lav.g, lav.b, 0.9) if lleno else Color(vio.r, vio.g, vio.b, 0.18)
			PixelDibujo.arco(ov, c, 118.0, a0, a0 + TAU / 4.0 - 0.24, col2, 2 if lleno else 1)
			if lleno:
				var pl := VeloConst.PLATA
				PixelDibujo.arco(ov, c, 126.0, a0, a0 + TAU / 4.0 - 0.24, Color(pl.r, pl.g, pl.b, 0.6), 1)
