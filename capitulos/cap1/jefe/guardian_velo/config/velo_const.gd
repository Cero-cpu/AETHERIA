class_name VeloConst
extends RefCounted
## Constantes del Guardián del Velo: escenas de ataques, paleta y datos de animación.

const ESC_ONDA := preload("res://capitulos/cap1/jefe/onda_suelo.tscn")
const ESC_FRAGMENTO := preload("res://capitulos/cap1/jefe/fragmento_caida.tscn")
const ESC_BARRIDO := preload("res://capitulos/cap1/jefe/barrido.tscn")
const ESC_ORBE := preload("res://capitulos/cap1/jefe/orbe_luz.tscn")
const ESC_PUNTO := preload("res://capitulos/cap1/jefe/punto_vulnerable.tscn")
const ESC_CORRIENTE := preload("res://capitulos/cap1/jefe/corriente_magica.tscn")
const SHADER := preload("res://capitulos/cap1/jefe/capas_velo.gdshader")

const PLATA := Color("#C9D3E0")
const VIOLETA := Color("#8C6BE0")
const INDIGO := Color("#2A1B6A")
const LAVANDA := Color("#CDBBFF")

const FRAMES_IDLE := [10, 11, 12, 13, 14, 15, 16, 17, 16, 15, 14, 13, 12, 11]
const FRAMES_BRAZO := [20, 21, 22, 23, 24, 25, 26]
const CENTRO_Y := -75.0 ## centro visual del cuerpo respecto a los pies
const OFFSETS_PUNTOS := [Vector2(34, -30), Vector2(34, -75), Vector2(34, -120)] ## corazones en columna, misma x y separación 45 px
## Sprite animado: hojas de «Angel boss» (assets/cap1/jefe/angel, frames de 256 con los pies en y=240).
## ESC_ANGEL deja a la jefa a la misma altura en pantalla que el diseño anterior (≈130 px).
## Forma 1 (con guadaña): idle, alzar, golpe_suelo, barrido, herida.
## Transición: pierde (cae de rodillas, suelta el arma y se levanta) -> despertar.
## Forma 2 (magia, sin arma): idle2, magia, golpe2, derrota.
const ESC_ANGEL := 1.0 / 0.3 * 0.956
const PIES_ANGEL := 112.0 ## px del centro del frame (128) a los pies (240)
## Animaciones de ataque: [frame donde se sostiene la carga, frame del impacto]. Tras el impacto siguen
## hasta el final (la recuperación está dibujada) y vuelven solas al idle de su forma.
const ANIM_ATAQUE := {"alzar": [8, 8], "golpe_suelo": [5, 7], "barrido": [8, 12], "magia": [6, 7]}
