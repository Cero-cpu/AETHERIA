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

# FadeRect es un nodo hijo definido en scene_manager.tscn — sin código generador
@onready var fade_rect: ColorRect = $FadeRect

## Funde la pantalla a `alfa` (1 = negro). Se puede esperar con await.
func fundido(alfa: float, dur := 0.4) -> void:
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", alfa, dur)
	await t.finished

## rapido = true: fundido corto (cruzar el borde de una sala); false: fundido largo (viaje, cinemáticas).
func change_scene(scene_path: String, destination_door_id: String, rapido := false) -> void:
	if cambiando:
		return
	cambiando = true
	var dur_out := 0.14 if rapido else 0.5
	var dur_in := 0.22 if rapido else 0.5
	destino = {"ruta": scene_path, "spawn": destination_door_id}
	current_spawn_door_id = destination_door_id
	
	# 1. Fade Out (La pantalla se funde a negro)
	var tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, dur_out)
	await tween.finished
	
	# 2. Cambiar de escena
	var error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		print("Error al cambiar a la escena: ", scene_path)
		cambiando = false
		destino = {"ruta": "", "spawn": ""}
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
	
	# 4. Fade In (La pantalla vuelve a la normalidad)
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "color:a", 0.0, dur_in)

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
