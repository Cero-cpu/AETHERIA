class_name PantallaCamara
extends PantallaModulo
## Cámara libre del mapa (coordenadas de mapa): centro y zoom con objetivo suavizado, límites y conversiones.

var centro := Vector2.ZERO
var centro_obj := Vector2.ZERO
var zoom := 0.4
var zoom_obj := 0.4
var zoom_min := 0.05
var limites := Rect2()


## Límites = salas visitadas y sus vecinas; zoom mínimo = todo eso cabe en pantalla.
func preparar() -> void:
	limites = PantallaLimites.calcular()
	var vista := tam_vista()
	var caja := limites
	zoom_min = minf((vista.x - 180.0) / (caja.size.x + 400.0), vista.y / (caja.size.y + 400.0))   # deja libre la columna de botones
	zoom_obj = clampf(vista.x / PantallaConfig.VISTA_INICIAL, zoom_min, PantallaConfig.ZOOM_MAX)
	zoom = zoom_obj
	centro_obj = pos_jugador()
	limitar()
	centro = centro_obj


func tam_vista() -> Vector2:
	return p.lienzo.size if p.lienzo.size.x > 0.0 else p.get_viewport_rect().size


func pos_jugador() -> Vector2:
	var j := p.get_tree().get_first_node_in_group("player") as Node2D
	if j != null and DatosMapa.salas().has(Mundo.sala_actual):
		return DatosMapa.a_mapa(Mundo.sala_actual, j.global_position)
	return limites.get_center()


func centrar_en_jugador() -> void:
	centro_obj = pos_jugador()
	limitar()


func zoom_por(f: float, ancla_pantalla = null) -> void:
	var nuevo := clampf(zoom_obj * f, zoom_min, PantallaConfig.ZOOM_MAX)
	if ancla_pantalla is Vector2:
		# mantiene fijo bajo el dedo/ratón el punto del mapa que había allí
		var antes := a_mapa(ancla_pantalla, centro_obj, zoom_obj)
		zoom_obj = nuevo
		var despues := a_mapa(ancla_pantalla, centro_obj, zoom_obj)
		centro_obj += antes - despues
	else:
		zoom_obj = nuevo
	limitar()


func a_mapa(pos: Vector2, c: Vector2, z: float) -> Vector2:
	return c + (pos - tam_vista() * 0.5) / z


func mover_pantalla(delta_px: Vector2) -> void:
	centro_obj -= delta_px / zoom_obj
	limitar()


func limitar() -> void:
	var medio := tam_vista() * 0.5 / zoom_obj
	var r := limites.grow(200.0)
	for eje in 2:
		var mn := r.position[eje] + medio[eje]
		var mx := r.end[eje] - medio[eje]
		centro_obj[eje] = r.get_center()[eje] if mn > mx else clampf(centro_obj[eje], mn, mx)


## Suavizado hacia el objetivo (se llama cada fotograma con el mapa abierto).
func suavizar(delta: float) -> void:
	var t := clampf(delta * 12.0, 0.0, 1.0)
	zoom = lerpf(zoom, zoom_obj, t)
	centro = centro.lerp(centro_obj, t)
