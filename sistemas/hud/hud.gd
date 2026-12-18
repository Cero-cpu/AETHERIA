class_name HudPrincipal
extends CanvasLayer
## Autoload Hud. Interfaz construida por código (estilo fantasía oscura índigo/violeta/teal/dorado, a juego con
## la caja de diálogo). API pública estable: no cambiar firmas. La lógica vive en los módulos de esta carpeta.

var jugador: PersonajeBase = null
var jug := HudJugador.new(self)
var obj := HudObjetivo.new(self)
var conv := HudConvergencia.new(self)
var ind := HudIndicacion.new(self)
var jefe := HudJefe.new(self)
var mapa := HudMapa.new(self)
var inter := HudInteractuar.new(self)
var cine := HudCine.new(self)
var tactil := HudTactil.new(self)
var _raiz: Control
var _contenido: Control          # se oculta en modo cine


func _ready() -> void:
	visible = false
	HudConstruccion.new(self).construir()
	EstadoJuego.ingredientes_cambiados.connect(jug.on_ingredientes)
	EstadoJuego.habilidades_cambiadas.connect(tactil.on_habilidades)
	jug.refrescar_ingredientes()


func activar(p) -> void:
	desactivar()
	jugador = p
	visible = true
	jug.activar(p)
	obj.reiniciar()
	modo_cine(false)
	jug.refrescar_ingredientes()
	tactil.on_habilidades(EstadoJuego.habilidades)


func desactivar() -> void:
	jug.desactivar(jugador)
	jugador = null
	visible = false


func mostrar_objetivo(texto: String) -> void:
	obj.mostrar(texto)


func completar_objetivo() -> void:
	obj.completar()


func mostrar_indicacion(texto_pc: String, texto_movil: String, accion: String = "") -> void:
	ind.mostrar(texto_pc, texto_movil, accion)


func ocultar_indicacion() -> void:
	ind.ocultar()


func mostrar_jefe(nombre: String, vida: float, vida_max: float) -> void:
	jefe.mostrar(nombre, vida, vida_max)


func actualizar_jefe(v: float, m: float) -> void:
	jefe.set_barra(v, m)


func ocultar_jefe() -> void:
	jefe.ocultar()


func ocultar_carga_convergencia() -> void:
	conv.ocultar()


func mostrar_carga_convergencia(actual: int, total: int) -> void:
	conv.mostrar(actual, total)


func mostrar_boton_interactuar(objetivo: Node) -> void:
	inter.mostrar(objetivo)


func ocultar_boton_interactuar() -> void:
	inter.ocultar()


func modo_cine(activo: bool) -> void:
	cine.modo_cine(activo)


func pausar_botones_tactiles(pausar: bool) -> bool:
	return tactil.pausar(pausar)


func destello(color: Color, dur: float) -> void:
	cine.destello(color, dur)
