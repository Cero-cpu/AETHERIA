class_name DibujoMapa
extends RefCounted
## Dibujo compartido por el minimapa y la pantalla de mapa. Solo lectura de Mundo y DatosMapa.
## Todo se dibuja con sprites (paneles de 9 trozos y PNG de assets/ui/mapa); no hay formas dibujadas por código.
## API pública estable; la lógica vive en los módulos de dibujo/{recursos,sala,grande}.
## opciones: {"ui_x": 1|2 (escala del arte), "fuente": Font, "pulso": 0..1, "etiquetas": bool, "tam_fuente": int,
##            "cp_sel": String, "ancho_vista": float}

const FUENTE: Font = preload("res://assets/fuentes/PixelifySans.ttf")
const M := "res://assets/ui/mapa/"
const P := "res://assets/ui/paneles/"

const TEX_REMACHE: Texture2D = preload("res://assets/ui/decoracion/remache_violeta.png")
const TEX_REMACHE_ORO: Texture2D = preload("res://assets/ui/decoracion/remache_dorado.png")
const TEX_LINEA: Texture2D = preload("res://assets/ui/decoracion/linea_horizontal.png")
const TEX_SELECTOR: Texture2D = preload("res://assets/ui/mapa/selector.png")

const C_TEXTO := Color(0.933, 0.965, 0.996)
const C_CONTORNO := Color(0.024, 0.055, 0.086, 1.0)
const C_LINEA := Color(0.486, 0.678, 0.867, 0.8)


static func tex(nombre: String, ux: int) -> Texture2D:
	return DibujoRecursos.tex(nombre, ux)


static func estilo(nombre: String, ux: int) -> StyleBoxTexture:
	return DibujoRecursos.estilo(nombre, ux)


static func panel(ci: CanvasItem, nombre: String, rect: Rect2, ux: int, color := Color.WHITE) -> void:
	DibujoRecursos.panel(ci, nombre, rect, ux, color)


## Minimapa y variante pequeña: salas por paneles.
static func dibujar(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	DibujoSalas.dibujar(ci, xf, opciones)


static func icono_leyenda(ci: CanvasItem, tipo: String) -> void:
	DibujoLeyenda.icono(ci, tipo)


static func silueta(sid: String) -> Dictionary:
	return DibujoSilueta.obtener(sid)


static func colores_zona(sid: String) -> Dictionary:
	return DibujoGrande.colores_zona(sid)


static func sala_silueta(ci: CanvasItem, xf: Transform2D, sid: String, tinta: Color, relleno: Color, grosor := 3.0) -> void:
	DibujoTrazo.sala_silueta(ci, xf, sid, tinta, relleno, grosor)


## Mapa grande: salas por silueta, pasillos entre puertas, inexploradas punteadas y marcadores.
static func dibujar_grande(ci: CanvasItem, xf: Transform2D, opciones: Dictionary) -> void:
	DibujoGrande.dibujar(ci, xf, opciones)


## Nombres de zona (grandes, sobre sus salas visitadas) y de sala (si caben).
static func nombres_grande(ci: CanvasItem, xf: Transform2D, ancho_vista: float) -> void:
	DibujoNombres.dibujar(ci, xf, ancho_vista)
