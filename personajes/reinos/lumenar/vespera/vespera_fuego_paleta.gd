class_name VesperaFuegoPaleta
extends RefCounted
## Paleta y utilidades de color de la bola de fuego de Vespera (rampa de calor + tramado ordenado).

# Rampa de calor: del borde oscuro al núcleo blanco.
const C_BORDE := Color("2b0a55")
const C_OSCURO := Color("55189a")
const C_VIOLETA := Color("8a2fe0")
const C_MAGENTA := Color("c24cf2")
const C_ROSA := Color("ea8dff")
const C_CLARO := Color("fbd6ff")
const C_BLANCO := Color("fffaff")
const RAMPA: Array[Color] = [C_OSCURO, C_VIOLETA, C_MAGENTA, C_ROSA, C_CLARO, C_BLANCO]
const BAYER: Array[float] = [0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0]


static func hash_ruido(x: int, y: int, f: int) -> float:
	var h := (x * 374761393 + y * 668265263 + f * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0


## Color de la rampa según el calor (0..1) con tramado ordenado entre bandas (aspecto de pixel art).
static func color_calor(calor: float, x: int, y: int) -> Color:
	var umbral := (BAYER[(y & 3) * 4 + (x & 3)] / 16.0 - 0.5) * 0.10
	var h := clampf(calor + umbral, 0.0, 0.999)
	return RAMPA[int(h * RAMPA.size())]
