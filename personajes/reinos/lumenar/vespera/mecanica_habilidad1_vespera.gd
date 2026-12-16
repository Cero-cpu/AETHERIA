class_name MecanicaHabilidad1Vespera
extends MecanicaHabilidad

# ==============================================================================
# MECÁNICA DE HABILIDAD 1 (CHASQUIDO TEMPORAL) - VESPERA
# Ejecuta la animación "habilidad1" (chasquido de dedos) y despliega una
# onda de distorsión y parálisis del tiempo con desaturación cromática y
# resplandor arcano. Paraliza (stun) a todos los enemigos dentro del rango
# y congela todos los proyectiles enemigos en el aire.
# ==============================================================================

const ShaderParalisisScript = preload("res://personajes/reinos/lumenar/vespera/paralisis_tiempo_vespera.gdshader")

@export_category("Configuración Chasquido Temporal")
@export var delay_chasquido: float = 0.25 # Momento exacto del chasquido en la animación
@export var frame_chasquido: int = 4 # Cuadro de "habilidad1" donde chascan los dedos
@export var duracion_onda: float = 0.6 # Duración de la expansión de la onda temporal
@export var desaturacion_tiempo: float = 0.85

@export_category("Cooldown")
@export var cooldown_habilidad: float = 4.0 # Segundos entre usos

@export_category("Configuración Parálisis / Stun")
@export var radio_stun: float = 280.0 # Radio en píxeles del área de parálisis
@export var duracion_stun: float = 1.0 # Duración del stun en segundos

var _cooldown_hasta_ms: int = 0
var overlay_canvas: CanvasLayer = null
var color_rect_efecto: ColorRect = null
var material_shader: ShaderMaterial = null
var tween_efecto: Tween = null

# Lista de proyectiles actualmente congelados para limpiarlos si es necesario
var _proyectiles_congelados: Array = []

func ejecutar_mecanica() -> void:
	if not puede_ejecutar():
		return
	if Time.get_ticks_msec() < _cooldown_hasta_ms:
		return
	_cooldown_hasta_ms = Time.get_ticks_msec() + int(cooldown_habilidad * 1000.0)
		
	is_using_skill = true
	_notificar()
	if personaje:
		personaje.is_using_skill = true
		if personaje.has_method("reproducir_sonido_habilidad"):
			personaje.reproducir_sonido_habilidad()
		var anim = _determinar_animacion()
		action_timer = personaje.play_action_anim(anim)
		
		# Calcular la sincronización al final de la animación (13 FPS)
		var delay_efecto: float = action_timer
		if personaje.animated_sprite and personaje.animated_sprite.sprite_frames:
			if personaje.animated_sprite.sprite_frames.has_animation(anim):
				var count = personaje.animated_sprite.sprite_frames.get_frame_count(anim)
				var fps = personaje.animated_sprite.sprite_frames.get_animation_speed(anim)
				if fps > 0.0 and count > 0:
					# Disparar en el cuadro del chasquido (la chispa en los dedos)
					var f := mini(frame_chasquido, count - 1)
					var t := 0.0
					for i in f:
						t += personaje.animated_sprite.sprite_frames.get_frame_duration(anim, i)
					delay_efecto = t / fps
		
		# Programar la activación del efecto visual del chasquido justo al final de la animación
		var tree = personaje.get_tree()
		if tree:
			tree.create_timer(delay_efecto, false).timeout.connect(_activar_chasquido_temporal)

func _activar_chasquido_temporal() -> void:
	if not is_instance_valid(personaje) or personaje.is_dead or personaje.is_hit:
		return
		
	_crear_overlay_pantalla()
	_animar_efecto_temporal()
	_aplicar_stun_enemigos_en_rango()
	_congelar_proyectiles_en_rango()
	_invocar_sello_astral()

## Sello Astral: zona de control de área en el suelo delante de Vespera.
func _invocar_sello_astral() -> void:
	if not is_instance_valid(personaje):
		return
	var dir_x: float = 1.0 if personaje.facing_direction >= 0.0 else -1.0
	var pos: Vector2 = personaje.global_position + Vector2(dir_x * 36.0, 0.0)
	# Suelo: raycast hacia abajo desde un poco por encima (cubre salto y escalones)
	var suelo := SelloAstral.proyectar_al_suelo(personaje.get_world_2d(), pos + Vector2(0, -20))
	if suelo != pos + Vector2(0, -20):
		pos = suelo
	var sello := SelloAstral.invocar_en(pos)
	if sello:
		sello.global_position = pos

func _aplicar_stun_enemigos_en_rango() -> void:
	if not is_instance_valid(personaje):
		return

	var tree = personaje.get_tree()
	if not tree:
		return

	var pos_centro = personaje.global_position
	var rango_sq = radio_stun * radio_stun

	var enemigos = tree.get_nodes_in_group("enemigos")
	for enemigo in enemigos:
		if not is_instance_valid(enemigo) or enemigo == personaje:
			continue

		var dist_sq = pos_centro.distance_squared_to(enemigo.global_position)
		if dist_sq <= rango_sq:
			if enemigo.has_method("aplicar_stun"):
				enemigo.aplicar_stun(duracion_stun)

# ==============================================================================
# CONGELAMIENTO DE PROYECTILES ENEMIGOS
# Busca proyectiles en el grupo "proyectiles_enemigos" dentro del radio de stun.
# Los congela desactivando _physics_process y aplicando un tinte visual.
# Después de duracion_stun los descongela o destruye si ya no son válidos.
# También detecta genéricamente cualquier Area2D con "direccion" y "velocidad"
# que no pertenezca al jugador.
# ==============================================================================

func _congelar_proyectiles_en_rango() -> void:
	if not is_instance_valid(personaje):
		return

	var tree = personaje.get_tree()
	if not tree:
		return

	var pos_centro = personaje.global_position
	var rango_sq = radio_stun * radio_stun

	# Buscar por grupo "proyectiles_enemigos"
	var proyectiles = tree.get_nodes_in_group("proyectiles_enemigos")
	
	# También buscar genéricamente nodos que tengan "direccion" y "velocidad"
	# y que no sean del jugador (para soportar futuros enemigos sin grupo)
	var proyectiles_genericos = tree.get_nodes_in_group("proyectiles")
	for p in proyectiles_genericos:
		if p not in proyectiles:
			proyectiles.append(p)

	for proyectil in proyectiles:
		if not is_instance_valid(proyectil):
			continue
		# No congelar proyectiles propios del jugador
		if proyectil.is_in_group("jugador") or proyectil is ProyectilVespera:
			continue
		if proyectil.owner is PersonajeBase:
			continue

		var dist_sq = pos_centro.distance_squared_to(proyectil.global_position)
		if dist_sq <= rango_sq:
			_congelar_proyectil(proyectil)

	# Programar descongelamiento
	if _proyectiles_congelados.size() > 0:
		var timer_desc = tree.create_timer(duracion_stun, false)
		timer_desc.timeout.connect(_descongelar_todos_proyectiles)

func _congelar_proyectil(proyectil: Node) -> void:
	if not is_instance_valid(proyectil):
		return
	# Evitar congelar dos veces
	if proyectil in _proyectiles_congelados:
		return

	# Pausar el procesamiento de físicas (detiene el movimiento)
	proyectil.set_physics_process(false)
	
	# Desactivar las colisiones temporalmente para que no dañe mientras está congelado
	if proyectil is Area2D:
		proyectil.set_deferred("monitoring", false)

	# Efecto visual: tinte violeta-azulado de "congelado en el tiempo"
	if "modulate" in proyectil:
		proyectil.set_meta("_modulate_pre_congelar", proyectil.modulate)
		proyectil.modulate = Color(0.6, 0.5, 1.0, 0.85)

	# Si tiene un AnimatedSprite2D, pausarlo
	var anim_sprite = proyectil.get_node_or_null("AnimatedSprite2D")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.pause()
	
	# Si tiene un SpriteOrbe u otro nodo visual, tintarlo también
	var sprite_orbe = proyectil.get_node_or_null("SpriteOrbe")
	if sprite_orbe and "modulate" in sprite_orbe:
		sprite_orbe.set_meta("_modulate_pre_congelar", sprite_orbe.modulate)
		sprite_orbe.modulate = Color(0.6, 0.5, 1.0, 0.85)

	# Pausar partículas si las tiene
	var particulas = proyectil.get_node_or_null("Particulas")
	if particulas and particulas is CPUParticles2D:
		particulas.emitting = false

	_proyectiles_congelados.append(proyectil)

func _descongelar_todos_proyectiles() -> void:
	for proyectil in _proyectiles_congelados:
		_descongelar_proyectil(proyectil)
	_proyectiles_congelados.clear()

func _descongelar_proyectil(proyectil: Node) -> void:
	if not is_instance_valid(proyectil):
		return

	# Reactivar físicas
	proyectil.set_physics_process(true)
	
	# Reactivar colisiones
	if proyectil is Area2D:
		proyectil.set_deferred("monitoring", true)

	# Restaurar modulate original
	if "modulate" in proyectil and proyectil.has_meta("_modulate_pre_congelar"):
		proyectil.modulate = proyectil.get_meta("_modulate_pre_congelar")
		proyectil.remove_meta("_modulate_pre_congelar")
	
	# Reanudar AnimatedSprite2D
	var anim_sprite = proyectil.get_node_or_null("AnimatedSprite2D")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.play()
	
	# Restaurar SpriteOrbe
	var sprite_orbe = proyectil.get_node_or_null("SpriteOrbe")
	if sprite_orbe and "modulate" in sprite_orbe and sprite_orbe.has_meta("_modulate_pre_congelar"):
		sprite_orbe.modulate = sprite_orbe.get_meta("_modulate_pre_congelar")
		sprite_orbe.remove_meta("_modulate_pre_congelar")

	# Reactivar partículas
	var particulas = proyectil.get_node_or_null("Particulas")
	if particulas and particulas is CPUParticles2D:
		particulas.emitting = true

func _crear_overlay_pantalla() -> void:
	# Limpiar overlay anterior si existiera
	_limpiar_overlay()
	
	overlay_canvas = CanvasLayer.new()
	overlay_canvas.layer = 10 # Capa por encima del juego pero bajo la UI principal
	
	var back_buffer = BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	back_buffer.rect = Rect2(0, 0, 1920, 1080)
	overlay_canvas.add_child(back_buffer)
	
	color_rect_efecto = ColorRect.new()
	color_rect_efecto.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_rect_efecto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	material_shader = ShaderMaterial.new()
	material_shader.shader = ShaderParalisisScript
	
	# Calcular la posición en pantalla (0.0 a 1.0) del personaje para centrar la onda
	var centro_uv = Vector2(0.5, 0.5)
	if personaje:
		var viewport = personaje.get_viewport()
		if viewport:
			var camara = viewport.get_camera_2d()
			if camara:
				var pos_pantalla = camara.get_screen_center_position()
				var offset_cam = personaje.global_position - pos_pantalla
				var size_pantalla = viewport.get_visible_rect().size
				if size_pantalla.x > 0 and size_pantalla.y > 0:
					centro_uv = (size_pantalla * 0.5 + offset_cam) / size_pantalla
					centro_uv.x = clampf(centro_uv.x, 0.0, 1.0)
					centro_uv.y = clampf(centro_uv.y, 0.0, 1.0)

	material_shader.set_shader_parameter("centro_pantalla", centro_uv)
	material_shader.set_shader_parameter("progreso", 0.0)
	material_shader.set_shader_parameter("desaturacion", desaturacion_tiempo)
	material_shader.set_shader_parameter("brillo_relampago", 0.6)
	
	color_rect_efecto.material = material_shader
	overlay_canvas.add_child(color_rect_efecto)
	
	var tree = personaje.get_tree()
	if tree and tree.root:
		tree.root.add_child(overlay_canvas)

func _animar_efecto_temporal() -> void:
	if not material_shader:
		return
		
	if tween_efecto and tween_efecto.is_valid():
		tween_efecto.kill()
		
	tween_efecto = personaje.create_tween()
	
	# Destello inicial de chasquido
	tween_efecto.tween_property(material_shader, "shader_parameter/brillo_relampago", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# Expansión de la onda de tiempo congelado
	var tween_onda = personaje.create_tween()
	tween_onda.tween_property(material_shader, "shader_parameter/progreso", 1.0, duracion_onda).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	# Desvanecimiento progresivo del efecto al finalizar la onda
	tween_onda.tween_property(material_shader, "shader_parameter/desaturacion", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	tween_onda.finished.connect(_limpiar_overlay)

func _limpiar_overlay() -> void:
	if is_instance_valid(overlay_canvas):
		overlay_canvas.queue_free()
		overlay_canvas = null
	color_rect_efecto = null
	material_shader = null

func finalizar_habilidad() -> void:
	super.finalizar_habilidad()

func _exit_tree() -> void:
	_limpiar_overlay()
	# Asegurarnos de descongelar proyectiles si Vespera sale de la escena
	_descongelar_todos_proyectiles()
