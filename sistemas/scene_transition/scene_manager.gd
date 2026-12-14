extends CanvasLayer

## Tras colocar al jugador, antes del fade-in.
signal escena_lista(ruta: String, spawn_id: String)

var current_spawn_door_id: String = ""
## true desde el fade-out hasta colocar al jugador.
var cambiando := false
## El cambio en curso (lo usa Partida si la app se pausa a mitad).
var destino := {"ruta": "", "spawn": ""}
## Velocidad horizontal que se conserva al cruzar una puerta (estilo Hollow Knight).
var impulso_x := 0.0

## Música durante el cambio de sala (dB respecto a su nivel normal).
const MUSICA_TRANSICION_DB := -10.0
## Tamaño del escalón del iris (px del viewport).
const IRIS_BLOQUE := 6.0

var _iris: ColorRect
var _iris_centro := Vector2.ZERO

# FadeRect es un nodo hijo definido en scene_manager.tscn — sin código generador
@onready var fade_rect: ColorRect = $FadeRect

## Funde la pantalla a `alfa` (1 = negro). Se puede esperar con await.
func fundido(alfa: float, dur := 0.4) -> void:
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", alfa, dur)
	await t.finished

## rapido = true: transición corta (cruzar el borde de una sala); false: larga (viaje, cinemáticas).
## estilo: "auto" (iris si el destino es una sala del mundo y hay jugador en pantalla; si no, fundido),
## "iris" (círculo pixelado centrado en el jugador; cae a fundido si no hay jugador) o "fundido".
## tinte: color del fundido (por defecto negro); el iris siempre es negro.
func change_scene(scene_path: String, destination_door_id: String, rapido := false, estilo := "auto", tinte := Color.BLACK) -> void:
	if cambiando:
		return
	cambiando = true
	var dur_out := 0.14 if rapido else 0.5
	var dur_in := 0.22 if rapido else 0.5
	destino = {"ruta": scene_path, "spawn": destination_door_id}
	current_spawn_door_id = destination_door_id

	var usar_iris := _elegir_iris(scene_path, estilo)
	Audio.atenuar_musica(MUSICA_TRANSICION_DB, dur_out + 0.1)

	# 1. Cierre (la pantalla se tapa)
	if usar_iris:
		await _iris_cerrar(maxf(dur_out * 1.6, 0.3))
	else:
		fade_rect.color = Color(tinte.r, tinte.g, tinte.b, fade_rect.color.a)
		var tween = create_tween()
		tween.tween_property(fade_rect, "color:a", 1.0, dur_out)
		await tween.finished

	# 2. Cambiar de escena
	var error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		print("Error al cambiar a la escena: ", scene_path)
		cambiando = false
		destino = {"ruta": "", "spawn": ""}
		Audio.atenuar_musica(0.0, 0.5)
		if usar_iris:
			_iris_abrir(0.5, true)
		else:
			var t_err := create_tween()
			t_err.tween_property(fade_rect, "color:a", 0.0, 0.5)
		return

	# Esperar a que la escena se cargue por completo (2 frames por seguridad)
	await get_tree().process_frame
	await get_tree().process_frame

	# 3. Buscar al jugador y colocarlo en el Spawn Point correcto
	#    (await necesario porque internamente espera un frame para snapear la cámara)
	await _position_player_at_spawn()
	cambiando = false
	destino = {"ruta": "", "spawn": ""}
	escena_lista.emit(scene_path, current_spawn_door_id)

	# 4. Apertura (la pantalla vuelve a la normalidad) y la música vuelve a su nivel
	Audio.atenuar_musica(0.0, dur_in + 0.4)
	if usar_iris:
		_iris_abrir(maxf(dur_in * 2.0, 0.4))
	else:
		var tween_in = create_tween()
		tween_in.tween_property(fade_rect, "color:a", 0.0, dur_in)
		tween_in.tween_callback(func(): fade_rect.color = Color(0, 0, 0, 0))

# ---------------------------------------------------------------- iris

## ¿Se usa el iris? "auto": solo viajes entre salas del mundo (puertas, bordes, mapa) y con jugador visible.
func _elegir_iris(scene_path: String, estilo: String) -> bool:
	if estilo == "fundido":
		return false
	if _jugador_en_pantalla() == null:
		return false
	if estilo == "iris":
		return true
	return Mundo.existe(Mundo.id_de_ruta(scene_path))

func _jugador_en_pantalla() -> Node2D:
	var j := get_tree().get_first_node_in_group("player") as Node2D
	if j == null or not j.is_inside_tree():
		return null
	return j

## Posición del jugador (pecho) en coordenadas del viewport.
func _centro_jugador() -> Vector2:
	var tam := get_viewport().get_visible_rect().size
	var j := _jugador_en_pantalla()
	if j == null:
		return tam * 0.5
	var zoom := 1.0
	var cam := get_viewport().get_camera_2d()
	if cam:
		zoom = cam.zoom.x
	var c := j.get_global_transform_with_canvas().origin + Vector2(0.0, -24.0 * zoom)
	return c.clamp(Vector2.ZERO, tam)

func _asegurar_iris() -> void:
	if _iris != null:
		return
	_iris = ColorRect.new()
	_iris.name = "IrisRect"
	_iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://sistemas/scene_transition/iris.gdshader")
	_iris.material = m
	_iris.visible = false
	add_child(_iris)

func _radio_maximo(centro: Vector2) -> float:
	var tam := get_viewport().get_visible_rect().size
	var r := 0.0
	for esq in [Vector2.ZERO, Vector2(tam.x, 0), Vector2(0, tam.y), tam]:
		r = maxf(r, centro.distance_to(esq))
	return r + IRIS_BLOQUE * 2.0

## `radio` va primero para poder usarse con tween_method + bind(centro) (sin lambdas que capturen nodos).
func _fijar_iris(radio: float, centro: Vector2) -> void:
	if _iris == null:
		return
	var m := _iris.material as ShaderMaterial
	m.set_shader_parameter("centro", centro)
	m.set_shader_parameter("radio", radio)
	m.set_shader_parameter("tam_viewport", get_viewport().get_visible_rect().size)
	m.set_shader_parameter("bloque", IRIS_BLOQUE)

## Cierra el iris sobre el jugador hasta negro total.
func _iris_cerrar(dur: float) -> void:
	_asegurar_iris()
	var centro := _centro_jugador()
	var rmax := _radio_maximo(centro)
	_iris_centro = centro
	_fijar_iris(rmax, centro)
	_iris.visible = true
	var t := create_tween()
	t.tween_method(_fijar_iris.bind(centro), rmax, 0.0, dur) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await t.finished

## Abre el iris desde el jugador de la escena nueva (o desde el centro anterior si `mismo_centro`).
func _iris_abrir(dur: float, mismo_centro := false) -> void:
	_asegurar_iris()
	var centro := _iris_centro if mismo_centro else _centro_jugador()
	var rmax := _radio_maximo(centro)
	_fijar_iris(0.0, centro)
	_iris.visible = true
	var t := create_tween()
	t.tween_method(_fijar_iris.bind(centro), 0.0, rmax, dur) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_ocultar_iris)

func _ocultar_iris() -> void:
	if _iris != null:
		_iris.visible = false

func _position_player_at_spawn() -> void: # implicitly async due to awaits inside
	if current_spawn_door_id == "":
		return
		
	# Buscamos todos los nodos en el grupo "spawn_points"
	var spawn_points = get_tree().get_nodes_in_group("spawn_points")
	var target_spawn: Node2D = null
	
	for spawn in spawn_points:
		if spawn.has_method("get_door_id") and spawn.get_door_id() == current_spawn_door_id:
			target_spawn = spawn
			break
			
	if target_spawn != null:
		var players = get_tree().get_nodes_in_group("player") 
		if players.size() > 0:
			var player = players[0]
			# 1. Mover el jugador al spawn
			player.global_position = target_spawn.global_position
			if impulso_x != 0.0 and player is CharacterBody2D:
				player.velocity.x = impulso_x
			impulso_x = 0.0
			
			# 2. Snap de cámara: la forzamos a la nueva posición sin lerping
			#    para evitar el "acercón brusco" al regresar a una escena anterior.
			var camera = player.get_node_or_null("Camera2D")
			if camera is Camera2D:
				camera.position_smoothing_enabled = false
				camera.reset_smoothing()
				# Esperar un frame para que Godot procese la posición antes de reactivar el suavizado
				await get_tree().process_frame
				camera.position_smoothing_enabled = true
		else:
			print("Advertencia: No se encontró un jugador en el grupo 'player'.")
	elif current_spawn_door_id != "inicio":
		push_warning("SceneManager: no hay Spawn Point '%s'; se usa 'inicio'" % current_spawn_door_id)
		current_spawn_door_id = "inicio"
		await _position_player_at_spawn()
	else:
		print("Advertencia: No se encontró un Spawn Point con ID: ", current_spawn_door_id)
