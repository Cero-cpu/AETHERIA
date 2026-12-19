class_name PantallaMapa
extends Control
## Pantalla de mapa a pantalla completa, estilo metroidvania: cada sala con su forma real (siluetas de
## generar_siluetas_mapa.gd), pasillos entre puertas, zonas con nombre, marcadores y cámara libre.
## Pausa el juego mientras está abierta (process_mode = ALWAYS). La lógica vive en los módulos de pantalla/.
## Controles: «mapa» (M, Tab) o Esc cierra · flechas/WASD o arrastrar: mover · rueda, pellizco, +/−, LB/RB: zoom ·
## C o botón ◎: centrar en Vespera · tocar un cristal activo: viajar.

# estado compartido con los módulos
var lienzo: Control
var zona: Control
var lbl_zona: Label
var lbl_sala: Label
var lbl_progreso: Label
var lbl_sel: Label
var btn_viajar: Button
var botones_ocultos := false
var pulso := 0.0
var xf := Transform2D.IDENTITY
var sel := ""

var cam := PantallaCamara.new(self)
var seleccion := PantallaSeleccion.new(self)
var tactil := PantallaTactil.new(self)
var raton := PantallaRaton.new(self)
var teclado := PantallaTeclado.new(self)
var dib := PantallaDibujo.new(self)
var textos := PantallaTextos.new(self)
var proceso := PantallaProceso.new(self)
var apertura := PantallaApertura.new(self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	PantallaConstruccion.new(self).construir()


func esta_abierta() -> bool:
	return visible


## El Hud (autoload) crea esta pantalla: se accede a él sin tipado para no crear una dependencia circular de scripts.
func hud() -> Node:
	return get_node("/root/Hud")


func puede_abrir() -> bool:
	return proceso.puede_abrir()


func alternar() -> void:
	if visible:
		cerrar()
	else:
		abrir()


func abrir() -> void:
	if not visible and puede_abrir():
		apertura.abrir()


func cerrar(reanudar := true) -> void:
	if visible:
		apertura.cerrar(reanudar)


## La prueba de captura lo llama por nombre.
func _zoom_por(f: float, ancla_pantalla = null) -> void:
	cam.zoom_por(f, ancla_pantalla)


func _gui_input(event: InputEvent) -> void:
	if not tactil.evento(event):
		raton.evento(event)


func _process(delta: float) -> void:
	if visible:
		proceso.actualizar(delta)
	elif Input.is_action_just_pressed("mapa"):
		abrir()


func _input(event: InputEvent) -> void:
	proceso.esc_cierra(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		alternar()
