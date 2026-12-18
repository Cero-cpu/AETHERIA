class_name BolaFuegoArte
extends RefCounted
## Arte de la bola de fuego de Vespera, dibujado por código (sin imágenes externas ni IA).
## Se hornea una sola vez en Images (en un hilo, para no frenar el juego) y se reparte como SpriteFrames:
##   proyectil() — bola con cola de llamas que ondula (bucle de 8 cuadros)
##   impacto()   — estallido al chocar (una vez)
##   destello()  — fogonazo en la mano al lanzar (una vez)
## Los lienzos están a 3x del mundo: el sprite se usa con escala 1/3, igual que el resto del arte.
## Fachada: el dibujo vive en vespera_fuego_proyectil/estallido/paleta y los efectos en vespera_fuego_efectos.

const ESCALA := 1.0 / 3.0
const CUADROS_PROYECTIL := VesperaFuegoProyectil.CUADROS
const CUADROS_IMPACTO := VesperaFuegoEstallido.CUADROS_IMPACTO
const CUADROS_DESTELLO := VesperaFuegoEstallido.CUADROS_DESTELLO

# Colores usados fuera (proyectil_vespera.gd)
const C_ROSA := VesperaFuegoPaleta.C_ROSA
const C_VIOLETA := VesperaFuegoPaleta.C_VIOLETA

static var _imgs_proyectil: Array[Image] = []
static var _imgs_impacto: Array[Image] = []
static var _imgs_destello: Array[Image] = []
static var _tarea := -1
static var _frames_proy: SpriteFrames
static var _frames_imp: SpriteFrames
static var _frames_des: SpriteFrames


## Arranca el horneado en segundo plano (llamar pronto, p. ej. al crear a Vespera).
static func precalentar() -> void:
	if _tarea != -1 or not _imgs_proyectil.is_empty():
		return
	_tarea = WorkerThreadPool.add_task(_hornear, false, "bola_fuego_arte")


static func proyectil() -> SpriteFrames:
	_asegurar()
	if _frames_proy == null:
		_frames_proy = _a_frames(_imgs_proyectil, 16.0, true)
	return _frames_proy


static func impacto() -> SpriteFrames:
	_asegurar()
	if _frames_imp == null:
		_frames_imp = _a_frames(_imgs_impacto, 24.0, false)
	return _frames_imp


static func destello() -> SpriteFrames:
	_asegurar()
	if _frames_des == null:
		_frames_des = _a_frames(_imgs_destello, 30.0, false)
	return _frames_des


## Estallido en `pos`. escala 1 = impacto normal; 0.5 = chispazo pequeño al agotarse el proyectil.
static func lanzar_impacto(padre: Node, pos: Vector2, escala: float = 1.0) -> void:
	VesperaFuegoEfectos.lanzar_impacto(padre, pos, escala)


## Fogonazo en la mano al lanzar. `dir`: +1 derecha, -1 izquierda.
static func lanzar_destello(padre: Node, pos: Vector2, dir: float) -> void:
	VesperaFuegoEfectos.lanzar_destello(padre, pos, dir)


static func _asegurar() -> void:
	if not _imgs_proyectil.is_empty():
		return
	if _tarea == -1:
		_hornear()
	else:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1


static func _hornear() -> void:
	var p: Array[Image] = []
	for f in CUADROS_PROYECTIL:
		p.append(VesperaFuegoProyectil.dibujar(f))
	var i: Array[Image] = []
	for f in CUADROS_IMPACTO:
		i.append(VesperaFuegoEstallido.dibujar(VesperaFuegoEstallido.IMP, 1.0 * f / float(CUADROS_IMPACTO - 1), 1.0))
	var d: Array[Image] = []
	for f in CUADROS_DESTELLO:
		d.append(VesperaFuegoEstallido.dibujar_destello(1.0 * f / float(CUADROS_DESTELLO - 1)))
	_imgs_impacto = i
	_imgs_destello = d
	_imgs_proyectil = p   # el último: es el que indica "listo"


static func _a_frames(imgs: Array[Image], fps: float, bucle: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", bucle)
	sf.set_animation_speed("default", fps)
	for im in imgs:
		sf.add_frame("default", ImageTexture.create_from_image(im))
	return sf
