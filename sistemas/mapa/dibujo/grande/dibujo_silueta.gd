class_name DibujoSilueta
extends RefCounted
## Silueta de una sala (generar_siluetas_mapa.gd) convertida en cámara cerrada, en px de mundo locales:
## {"aire": Array[Rect2] (filas de espacio recorrible), "lineas": Array[PackedVector2Array] (contorno: techo,
## paredes, suelo y plataformas, con huecos en las puertas)}. {} si no hay silueta.

const SILUETAS := "res://capitulos/cap1/mapa/siluetas/"
const CELDA_SIL := 8.0

static var _siluetas: Dictionary = {}


static func obtener(sid: String) -> Dictionary:
	if _siluetas.has(sid):
		return _siluetas[sid]
	var res := {}
	var ruta := SILUETAS + sid + ".png"
	if ResourceLoader.exists(ruta):
		var img := (load(ruta) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var w := img.get_width()
		var h := img.get_height()
		var aire := PackedByteArray()
		aire.resize(w * h)
		for y in h:
			for x in w:
				var al := img.get_pixel(x, y).a
				aire[y * w + x] = 1 if al > 0.05 and al < 0.6 else 0
		var r0 := DatosMapa.rect_de(sid).position
		res = {"aire": DibujoSiluetaBordes.filas(aire, w, h, r0), "lineas": DibujoSiluetaBordes.lineas(aire, w, h, r0, sid)}
	_siluetas[sid] = res
	return res
