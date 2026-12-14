class_name DirectorEscena
extends Node
## Clase base de los directores de escena de capítulo.
## Heredar y sobrescribir secuencia() y _on_evento().

var jugador: PersonajeBase
@export var habilidades_iniciales: Array[String] = []
## Margen (px de mundo) bajo el suelo (y=0) hasta donde puede ver la camara; 0 = sin ajuste.
@export var limite_inferior_camara := 80.0
@export var zoom_camara := 2.0
## Puertas de vuelta bloqueadas mientras la sala no esté completa (primera pasada lineal).
@export var bloquear_atras_hasta_completar := true
var sala_id := ""
## true mientras corre el guion de primera vez.
var en_secuencia := false
## true mientras hay barras de cine (lo marca cine()); el rótulo de zona espera a que acabe.
var en_cine := false
## Falso en salas que ya traen su propio título (p. ej. la cabaña, que muestra la tarjeta de capítulo).
var anunciar_zona := true

## Perezoso: vale antes de super._ready().
func get_sala_id() -> String:
	if sala_id == "":
		sala_id = Mundo.id_de_escena(get_parent())
	return sala_id

func hecho(clave: String) -> bool:
	return EstadoJuego.hecho(get_sala_id(), clave)

func marcar(clave: String) -> void:
	EstadoJuego.marcar_hecho(get_sala_id(), clave)

func completa() -> bool:
	return hecho("completa")

func completar() -> void:
	marcar("completa")
	bloquear_conexiones(false)
	Partida.autoguardar("sala_completa")

func bloquear_conexiones(si: bool) -> void:
	for p in Mundo.puertas():
		p.habilitada = not si

func es_libre() -> bool:
	return completa() and not en_secuencia and jugador != null and not jugador.entrada_bloqueada and not DialogueManager.is_active

func _habilidades_efectivas() -> Array[String]:
	if habilidades_iniciales.has("__ninguna") or habilidades_iniciales.is_empty():
		return habilidades_iniciales.duplicate()      # restricción de sala / [] = todas
	var r: Array[String] = habilidades_iniciales.duplicate()
	for h in EstadoJuego.habilidades_desbloqueadas:
		if not r.has(h):
			r.append(h)
	return r

func _ready() -> void:
	jugador = get_tree().get_first_node_in_group("player") as PersonajeBase
	var zona_nueva := _zona_sin_visitar()   # antes de que preparar_sala marque la sala como visitada
	Mundo.preparar_sala(get_parent(), self)
	DialogueManager.event_triggered.connect(_on_evento)
	if jugador:
		jugador.personaje_murio.connect(_on_muerte)
		_aplicar_zoom()
		_ajustar_limite_camara()
		Hud.activar(jugador)
	EstadoJuego.desbloquear_habilidades(habilidades_iniciales)
	EstadoJuego.set_habilidades(_habilidades_efectivas())
	EstadoJuego.guardar_instantanea()
	EstadoJuego.reintentando = false
	_aplicar_audio()
	bloquear_conexiones(bloquear_atras_hasta_completar and not completa())
	en_secuencia = not completa()
	if zona_nueva != "" and anunciar_zona:
		_anunciar_zona(zona_nueva)
	await secuencia()
	en_secuencia = false

func _exit_tree() -> void:
	if DialogueManager.event_triggered.is_connected(_on_evento):
		DialogueManager.event_triggered.disconnect(_on_evento)

## Limite inferior de la camara = suelo (y≈0) + margen, para que el suelo quede en el tercio inferior
## y no se vea el relleno vacio del tilemap. Se reaplica tras los 2 frames en que CamaraBase fija sus limites.
func _ajustar_limite_camara() -> void:
	if limite_inferior_camara <= 0.0 or not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or jugador == null:
		return
	var cam := jugador.find_child("Camera2D", true, false) as Camera2D
	if cam:
		_fijar_limites(cam)

## Interiores (p. ej. la cabaña): la cámara no puede mostrar nada fuera de los tilemaps. El límite superior queda en el borde
## del tilemap y camara_base sube el zoom si la vista (pantallas anchas) no cabe. Lo activa la subclase en su _init().
var encerrar_camara := false

## Por defecto, limit_top debe dejar altura suficiente o Godot centra la cámara ignorando limit_bottom.
func _fijar_limites(cam: Camera2D) -> void:
	cam.limit_bottom = int(limite_inferior_camara)
	if encerrar_camara:
		if "ajustar_zoom_a_limites" in cam:
			cam.set("ajustar_zoom_a_limites", true)
	else:
		cam.limit_top = mini(cam.limit_top, cam.limit_bottom - 1000)

func _aplicar_zoom() -> void:
	var cam := jugador.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		cam = jugador.find_child("Camera2D", true, false) as Camera2D
	if cam:
		if "target_zoom" in cam:
			cam.set("target_zoom", Vector2(zoom_camara, zoom_camara))
		cam.zoom = Vector2(zoom_camara, zoom_camara)

## Virtual: audio de la escena. Claves: musica (String), ambiente (String o Array), superficie ("hierba"/"madera").
func audio_escena() -> Dictionary:
	return {}

func _aplicar_audio() -> void:
	var a := audio_escena()
	if a.is_empty():
		return
	Audio.superficie = a.get("superficie", "hierba")
	if a.has("musica"):
		Audio.musica(a["musica"], 1.5)
	Audio.ambiente(a.get("ambiente", ""))

## Virtual: guion de la escena.
func secuencia() -> void:
	pass

## Virtual: reacción a eventos "event" de los diálogos.
func _on_evento(_id: String) -> void:
	pass

func dialogo(ruta: String) -> void:
	DialogueManager.start_dialogue(ruta)
	await DialogueManager.dialogue_finished

func esperar(s: float) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(s).timeout

## Nombre de la zona de esta sala si nunca se ha entrado en ninguna de sus salas ("" si no es nueva).
func _zona_sin_visitar() -> String:
	var z := DatosMapa.zona_de(get_sala_id())
	if z.is_empty():
		return ""
	for id in z.get("salas", []):
		if Mundo.visitadas.has(id):
			return ""
	return str(z.get("nombre", ""))

## Muestra el rótulo de zona cuando no hay diálogo, cine ni cambio de escena en curso.
func _anunciar_zona(nombre: String) -> void:
	await esperar(1.2)
	var espera := 0.0
	while is_inside_tree() and espera < 30.0 and (DialogueManager.is_active or en_cine or SceneManager.cambiando):
		await esperar(0.3)
		espera += 0.3
	if is_inside_tree() and not DialogueManager.is_active and not en_cine:
		TituloCine.zona(nombre)

func cine(activo: bool) -> void:
	en_cine = activo
	if jugador:
		jugador.entrada_bloqueada = activo
		if not activo:
			jugador.direccion_forzada = 0.0
	Hud.modo_cine(activo)

func caminar_hasta(x: float) -> void:
	if jugador == null:
		return
	var estaba_bloqueado := jugador.entrada_bloqueada
	jugador.entrada_bloqueada = true
	var t := 0.0
	while is_inside_tree() and is_instance_valid(jugador) and t < 5.0:
		var dx := x - jugador.global_position.x
		if absf(dx) <= 6.0:
			break
		jugador.direccion_forzada = signf(dx)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t += get_physics_process_delta_time()
	if is_instance_valid(jugador):
		jugador.direccion_forzada = 0.0
		jugador.entrada_bloqueada = estaba_bloqueado

func objetivo(texto: String) -> void:
	Hud.mostrar_objetivo(texto)

func objetivo_ok() -> void:
	Hud.completar_objetivo()

func ir_a(ruta: String) -> void:
	SceneManager.change_scene(ruta, "inicio", false, "fundido")

func _on_muerte() -> void:
	await esperar(1.5)
	if is_inside_tree():
		Partida.reaparecer(self)
