extends DirectorEscena
## Escena 3: el bosque se marchita de izquierda a derecha; dos oleadas corruptas y la marca de la raíz plateada.
## Nodos con nombre unico (%): ParallaxMarchito, TintePaisaje, InteractuarArbol, BloqueoArbol, Oleada1, Oleada2,
## RaizEnergia, InteractuarRaiz, Salida, BloqueoSalida.

const D_EMBOSCADA := "res://sistemas/dialogue_system/dialogues/cap1/c1_e3_emboscada.json"
const D_MARCA := "res://sistemas/dialogue_system/dialogues/cap1/c1_e3_marca.json"
const HALO := "res://assets_externos/cap1/efectos/halo_teal_64.png"
const COLOR_GRIS := Color(0.72, 0.75, 0.82)

var _acciones: Array[String] = []
var paso := ""   ## etapa actual (depuracion y pruebas)

func _process(_d: float) -> void:
	if jugador == null:
		return
	var x := jugador.global_position.x
	%ParallaxMarchito.modulate.a = clampf(inverse_lerp(400.0, 1700.0, x), 0.0, 1.0)
	%TintePaisaje.color = Color.WHITE.lerp(COLOR_GRIS, clampf(inverse_lerp(300.0, 2100.0, x), 0.0, 1.0))

func audio_escena() -> Dictionary:
	return {"musica": "bosque_marchito", "ambiente": ["viento"]}

func secuencia() -> void:
	if jugador == null:
		return
	if completa():
		_modo_libre()
		return
	jugador.accion_ejecutada.connect(func(a: String): _acciones.append(a))
	%Salida.monitoring = false
	%InteractuarRaiz.habilitado = false
	await esperar(0.6)
	objetivo("Sigue el sendero")
	# Arbol (obligatorio): el dialogo lo lanza el Interactuable; e3_rugido sacude la camara
	paso = "arbol"
	objetivo("Examina el árbol")
	await %InteractuarArbol.interactuado
	if DialogueManager.is_active:
		await DialogueManager.dialogue_finished
	objetivo_ok()
	%BloqueoArbol.queue_free()
	await esperar(1.2)
	paso = "emboscada"
	await dialogo(D_EMBOSCADA)
	# Oleada 1 + Sello Astral
	objetivo("Sobrevive al ataque de las criaturas corrompidas")
	paso = "oleada1"
	var terminada := [false]
	%Oleada1.oleada_completada.connect(func(): terminada[0] = true)
	%Oleada1.iniciar()
	_acciones.clear()
	Hud.mostrar_indicacion("Sello Astral: L inmoviliza a los enemigos en una zona", "Sello Astral: botón de Habilidad 1", "habilidad_1")
	while is_inside_tree() and not terminada[0] and not _acciones.has("habilidad_1"):
		await get_tree().process_frame
	Hud.ocultar_indicacion()
	while is_inside_tree() and not terminada[0]:
		await get_tree().process_frame
	# Oleada 2 + control de area
	await esperar(1.0)
	paso = "oleada2"
	var terminada2 := [false]
	%Oleada2.oleada_completada.connect(func(): terminada2[0] = true)
	%Oleada2.iniciar()
	_acciones.clear()
	Hud.mostrar_indicacion("Control de área: el Sello mantiene a varias criaturas a distancia (L)", "Control de área: el Sello mantiene a varias criaturas a distancia", "habilidad_1")
	while is_inside_tree() and not terminada2[0] and not _acciones.has("habilidad_1"):
		await get_tree().process_frame
	Hud.ocultar_indicacion()
	while is_inside_tree() and not terminada2[0]:
		await get_tree().process_frame
	objetivo_ok()
	# Raiz plateada
	paso = "raiz"
	objetivo("Examina la energía plateada de la raíz")
	%InteractuarRaiz.habilitado = true
	await %InteractuarRaiz.interactuado
	%InteractuarRaiz.habilitado = false
	paso = "cinematica"
	await _cinematica_marca()
	objetivo_ok()
	paso = "salida"
	%BloqueoSalida.queue_free()
	%Salida.monitoring = true
	objetivo("Continúa hacia Lumenar")
	completar()

## Sala ya completada: sin árbol ni raíz interactivos, salida abierta, sin enemigos.
func _modo_libre() -> void:
	%BloqueoArbol.queue_free()
	%InteractuarArbol.habilitado = false
	%InteractuarRaiz.habilitado = false
	%BloqueoSalida.queue_free()
	%Salida.monitoring = true
	paso = "libre"

func _on_evento(id: String) -> void:
	if id == "e3_rugido":
		EfectosCine.sacudir(_camara(), 7.0, 1.4)

func _camara() -> Camera2D:
	return jugador.find_child("Camera2D", true, false) as Camera2D

func _cinematica_marca() -> void:
	cine(true)
	var cam := _camara()
	if cam:
		create_tween().tween_property(cam, "zoom", Vector2(4, 4), 1.0)
	await esperar(1.1)
	_chorro_plateado()
	await esperar(1.0)
	Hud.destello(Color(0.62, 0.64, 0.7), 0.7)
	await esperar(0.9)
	await dialogo(D_MARCA)
	EstadoJuego.flags["marca_muneca"] = true
	if cam:
		create_tween().tween_property(cam, "zoom", Vector2(zoom_camara, zoom_camara), 0.8)
	await esperar(0.8)
	cine(false)

## Particulas plateadas que viajan de la raiz a la muneca de Vespera.
func _chorro_plateado() -> void:
	var origen: Vector2 = %RaizEnergia.global_position + Vector2(0, -14)
	var tex := load(HALO) as Texture2D
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 28:
		var p := Sprite2D.new()
		p.texture = tex
		p.material = mat
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.modulate = Color(0.85, 0.89, 0.96, 0.0)
		p.scale = Vector2.ONE * randf_range(0.05, 0.12)
		p.z_index = 20
		get_parent().add_child(p)
		p.global_position = origen + Vector2(randf_range(-10, 10), randf_range(-6, 6))
		var tw := p.create_tween()
		tw.tween_interval(i * 0.03)
		tw.tween_property(p, "modulate:a", 1.0, 0.1)
		var meta := func() -> Vector2: return jugador.global_position + Vector2(6, -10)
		tw.tween_method(func(t: float): p.global_position = p.global_position.lerp(meta.call() + Vector2(0, sin(t * PI) * -14.0), t * 0.35 + 0.05), 0.0, 1.0, 0.9)
		tw.tween_property(p, "modulate:a", 0.0, 0.1)
		tw.tween_callback(p.queue_free)
