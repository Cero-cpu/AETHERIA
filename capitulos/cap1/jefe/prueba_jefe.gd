extends Node2D
## Arena de prueba del Guardián del Velo.
## Manual: abrir la escena y jugar. Con PRUEBA=auto ejecuta las 3 fases automáticamente;
## CAPTURAS=/ruta/dir guarda capturas jefe_*.png (requiere ventana).

const IZQ := -420.0
const DER := 520.0

@onready var jefe: GuardianVelo = $GuardianVelo
@onready var jugador: PersonajeBase = $Personaje/Vespera
var _ok := true
var _carpeta := ""
var _derrotado := false
var _plataformas: PlataformasLuz

func _ready() -> void:
	_construir_suelo()
	var cam := jugador.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.set("target_zoom", Vector2(1.6, 1.6))
		cam.zoom = Vector2(1.6, 1.6)
	var lista: Array[String] = ["ataque_basico", "dash", "habilidad_1"]
	EstadoJuego.set_habilidades(lista)
	Hud.activar(jugador)
	var puntos: Array[Vector2] = [Vector2(40, -20), Vector2(120, -120), Vector2(-190, -20), Vector2(-90, -100)]
	jefe.configurar(jugador, puntos, IZQ, DER)
	_plataformas = PlataformasLuz.new()
	_plataformas.desplazamiento_x = -920.0   # la tabla está en coordenadas de la plaza (jefe en x=1180)
	add_child(_plataformas)
	_plataformas.activar_fase(1)
	jefe.fase_cambiada.connect(_plataformas.activar_fase)
	jefe.derrotado.connect(func(): _derrotado = true)
	jefe.fase_cambiada.connect(func(n): print("[jefe] fase ", n))
	jefe.convergencia_lista.connect(func(): print("[jefe] convergencia_lista"))
	await get_tree().create_timer(0.6).timeout
	if OS.get_environment("PRUEBA") == "auto":
		_carpeta = OS.get_environment("CAPTURAS")
		await _auto()
	else:
		jefe.esperar_dialogo_final = false
		jefe.iniciar()

func _construir_suelo() -> void:
	var t: TileMapLayer = $Suelo
	for x in range(-32, 36):
		var a := x % 2 == 0
		t.set_cell(Vector2i(x, 0), 0, Vector2i(8 if a else 9, 0))
		t.set_cell(Vector2i(x, 1), 0, Vector2i(8 if a else 9, 1))
		t.set_cell(Vector2i(x, 2), 0, Vector2i(8 if a else 9, 1))
	for x in range(-8, -3):
		t.set_cell(Vector2i(x, -4), 0, Vector2i(8 if x % 2 == 0 else 9, 4))
	for x in range(4, 9):
		t.set_cell(Vector2i(x, -6), 0, Vector2i(8 if x % 2 == 0 else 9, 4))

func _cap(nombre: String) -> void:
	if _carpeta == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/jefe_%s.png" % [_carpeta, nombre])

func _chk(cond: bool, msg: String) -> void:
	print(("PASS " if cond else "FAIL ") + msg)
	if not cond:
		_ok = false

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _esperar_ataque(cls: String, tope := 25.0) -> Node:
	var t := 0.0
	while t < tope:
		for n in jefe.get_node("Ataques").get_children():
			if n.get_script() and n.get_script().get_global_name() == cls:
				return n
		await get_tree().process_frame
		t += get_process_delta_time()
	return null

func _auto() -> void:
	# daño real de un ataque (sin invulnerabilidad)
	var v0 := jugador.vida_actual
	var o: OndaSuelo = load("res://capitulos/cap1/jefe/onda_suelo.tscn").instantiate()
	add_child(o)
	o.global_position = Vector2(jugador.global_position.x, 0)
	o.configurar(1.0, 0.05, 10.0, 12.0, IZQ, DER)
	await _esperar(0.6)
	_chk(is_equal_approx(v0 - jugador.vida_actual, 12.0), "onda hace 12 de daño (vida %s -> %s)" % [v0, jugador.vida_actual])
	jugador.global_position = Vector2(60, -30)
	await _esperar(0.9)
	jefe.iniciar()
	Engine.time_scale = 1.0
	# --- fase 1
	var onda := await _esperar_ataque("OndaSuelo")
	_chk(onda != null, "fase 1: aparece onda_suelo")
	await _esperar(0.35)
	jugador.invulnerable = true
	await _cap("f1_onda_aviso")
	var frag := await _esperar_ataque("FragmentoCaida")
	_chk(frag != null, "fase 1: aparecen fragmentos")
	await _esperar(0.45)
	await _cap("f1_fragmentos_aviso")
	await _esperar(0.9)
	await _cap("f1_fragmentos_impacto")
	var bar := await _esperar_ataque("Barrido")
	_chk(bar != null, "fase 1: aparece barrido")
	await _esperar(0.55)
	await _cap("f1_barrido_aviso")
	await _esperar(0.45)
	await _cap("f1_barrido_rayo")
	Engine.time_scale = 3.0
	var t := 0.0
	while jefe.fase < 2 and t < 60.0:
		jugador.invulnerable = true
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0
	_chk(jefe.fase == 2, "paso a fase 2")
	await _esperar(1.8)
	jugador.invulnerable = true
	# --- fase 2
	var pts: Array = jefe._vivos.duplicate()
	_chk(pts.size() == 3, "3 puntos vulnerables")
	await _cap("f2_escudados")
	var p0: PuntoVulnerable = pts[0]
	var vid := p0.vida
	p0.recibir_dano(20.0, Vector2.ZERO)
	_chk(p0.vida == vid, "punto escudado no recibe daño")
	for p in pts:
		p.aplicar_stun(0.4)
	_chk(p0.expuesto, "aplicar_stun expone el punto")
	await _esperar(0.5)
	await _cap("f2_expuestos")
	p0.recibir_dano(20.0, jugador.global_position)
	_chk(is_equal_approx(p0.vida, vid - 20.0), "punto expuesto recibe daño")
	await _esperar(4.3)
	_chk(not p0.expuesto, "el punto vuelve a escudarse tras 4 s")
	for p in pts:
		p.aplicar_stun(0.4)
	await _esperar(0.2)
	for p in pts:
		p.recibir_dano(30.0, jugador.global_position)
	await _esperar(0.1)
	await _cap("f2_golpeados")
	for p in pts:
		p.recibir_dano(100.0, jugador.global_position)
	await _esperar(0.3)
	jugador.global_position = Vector2(-300, -30)
	# --- fase 3
	_chk(jefe.fase == 3, "paso a fase 3")
	# transformación: pierde la fase 1 (cae de rodillas, suelta la guadaña) y despierta la forma mágica
	jugador.invulnerable = true
	var tt := 0.0
	jugador.global_position = Vector2(jefe.global_position.x - 150.0, -30)   # cámara cerca para las capturas
	while get_tree().get_nodes_in_group("corrientes_jefe").size() < 4 and tt < 10.0:
		if tt >= 4.0:
			jugador.global_position = Vector2(-300, -30)   # lejos de donde aparecen las luces
		await _esperar(0.25)
		tt += 0.25
		if is_equal_approx(tt, 1.5):
			await _cap("f3_pierde")
		elif is_equal_approx(tt, 3.75):
			await _cap("f3_despertar")
	_chk(jefe._forma == 2, "transformación a la forma mágica (%.1f s)" % tt)
	await _esperar(0.6)
	await _cap("f3_corrientes")
	var cs := get_tree().get_nodes_in_group("corrientes_jefe")
	_chk(cs.size() == 4, "4 corrientes magicas")
	var orbe := await _esperar_ataque("OrbeLuz", 25.0)
	_chk(orbe != null, "fase 3: aparecen orbes de luz (ataque mágico)")
	await _esperar(0.9)
	await _cap("f3_orbes")
	jugador.invulnerable = true
	var i := 0
	for c in cs:
		if is_instance_valid(c):
			jugador.invulnerable = true
			jugador.velocity = Vector2.ZERO
			jugador.global_position = c.global_position
			await _esperar(0.25)
			i += 1
			if i == 2:
				await _cap("f3_media_barrera")
	await _esperar(0.5)
	_chk(EstadoJuego.ingredientes.get("corriente", 0) == 4, "4 corrientes recogidas")
	_chk(EstadoJuego.habilidades.has("habilidad_definitiva"), "habilidad_definitiva habilitada")
	jugador.global_position = Vector2(-20, -30)
	await _cap("f3_barrera_completa")
	# ultimate real con la entrada del jugador (así se prueba la levitación posterior)
	var lista := false
	jefe.convergencia_lista.connect(func(): lista = true)
	jugador.entrada_bloqueada = false
	Input.action_press("habilidad_definitiva")
	await get_tree().create_timer(0.15).timeout
	Input.action_release("habilidad_definitiva")
	var ant := _derrotado
	if not lista:
		await jefe.convergencia_lista
	await _esperar(1.0)
	_chk(not _derrotado and not ant, "espera continuar_final antes de la secuencia final")
	await _cap("f3_dialogo")
	_chk(jugador.levitando, "Vespera levita tras la ultimate")
	_chk(jugador.global_position.y < -40.0, "Vespera está en el aire (y=%.0f)" % jugador.global_position.y)
	jefe.continuar_final()
	await _esperar(1.1)
	await _cap("final_sello")
	await _esperar(0.9)
	await _cap("final_destello")
	await _esperar(0.8)
	await _cap("final_desintegra")
	var t2 := 0.0
	while not _derrotado and t2 < 8.0:
		await get_tree().process_frame
		t2 += get_process_delta_time()
	_chk(_derrotado, "derrotado emitido")
	await _esperar(0.8)
	await _cap("final_lluvia")
	print("RESULTADO: ", "OK" if _ok else "FALLOS")
	get_tree().quit(0 if _ok else 1)
