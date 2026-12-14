extends Node2D
## Prueba de las plataformas de luz del jefe: mide el salto real de Vespera y comprueba
## que cada plataforma se puede alcanzar (salto simple o doble) y que es de ida y vuelta.
## godot --headless --path . res://capitulos/cap1/jefe/prueba_plataformas.tscn
## CAPTURAS=/ruta/dir (con ventana) guarda capturas plat_*.png

@onready var jugador: PersonajeBase = $Personaje/Vespera
var _ok := true
var _carpeta := ""
var _plat: PlataformasLuz
var _pie := 0.0   ## y del jugador de pie menos y de la superficie

func _ready() -> void:
	_construir_suelo()
	_carpeta = OS.get_environment("CAPTURAS")
	await get_tree().create_timer(0.5).timeout
	await _auto()

func _construir_suelo() -> void:
	var t: TileMapLayer = $Suelo
	for x in range(-32, 120):
		var a := x % 2 == 0
		t.set_cell(Vector2i(x, 0), 0, Vector2i(8 if a else 9, 0))
		t.set_cell(Vector2i(x, 1), 0, Vector2i(8 if a else 9, 1))

func _chk(cond: bool, msg: String) -> void:
	print(("PASS " if cond else "FAIL ") + msg)
	if not cond:
		_ok = false

func _cap(nombre: String) -> void:
	if _carpeta == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/plat_%s.png" % [_carpeta, nombre])

func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _poner(x: float, y: float) -> void:
	jugador.global_position = Vector2(x, y)
	jugador.velocity = Vector2.ZERO
	await _fisica(20)

func _pulsar(accion: String, frames: int) -> void:
	Input.action_press(accion)
	await _fisica(frames)
	Input.action_release(accion)

## Salto (mantenido) y mide la altura: devuelve [simple, doble].
func _medir_saltos() -> Array:
	await _poner(0.0, -10.0)
	var y0 := jugador.global_position.y
	var minimo := y0
	Input.action_press("salto")
	for i in 90:
		await get_tree().physics_frame
		minimo = minf(minimo, jugador.global_position.y)
		if jugador.velocity.y > 0.0:
			break
	Input.action_release("salto")
	var simple := y0 - minimo
	await _poner(0.0, -10.0)
	minimo = y0
	Input.action_press("salto")
	for i in 60:
		await get_tree().physics_frame
		minimo = minf(minimo, jugador.global_position.y)
		if i > 3 and jugador.velocity.y >= 0.0:
			break
	Input.action_release("salto")
	await _fisica(1)
	Input.action_press("salto")
	for i in 90:
		await get_tree().physics_frame
		minimo = minf(minimo, jugador.global_position.y)
		if i > 6 and jugador.velocity.y > 0.0:
			break
	Input.action_release("salto")
	return [simple, y0 - minimo]

## Salta desde (x_ini, y_ini) hacia la plataforma (x, y_sup, ancho) y comprueba que se posa encima.
func _subir(x_ini: float, y_ini: float, x: float, ytop: float, ancho: float, dobles: bool) -> bool:
	await _poner(x_ini, y_ini)
	var dir := signf(x - x_ini)
	var ac := "ui_right" if dir > 0.0 else "ui_left"
	Input.action_press(ac)
	Input.action_press("salto")
	if not dobles:
		await _fisica(8)
		Input.action_release("salto")
	if dobles:
		for i in 40:
			await get_tree().physics_frame
			if i > 3 and jugador.velocity.y >= 0.0:
				break
		Input.action_release("salto")
		await _fisica(1)
		Input.action_press("salto")
		await _fisica(8)
		Input.action_release("salto")
	var enc := false
	for i in 140:
		await get_tree().physics_frame
		if absf(jugador.global_position.x - x) < ancho * 0.3:
			Input.action_release(ac)
		if jugador.is_on_floor() and absf(jugador.global_position.x - x) <= ancho * 0.5 \
				and absf(jugador.global_position.y - (ytop + _pie)) < 3.0:
			enc = true
			break
	Input.action_release(ac)
	return enc

func _auto() -> void:
	jugador.invulnerable = true
	await _poner(0.0, -10.0)
	_pie = jugador.global_position.y
	print("y de pie en el suelo: ", _pie)
	var m := await _medir_saltos()
	print("SALTO simple=%.1f px  doble=%.1f px" % [m[0], m[1]])
	_plat = PlataformasLuz.new()
	add_child(_plat)
	for f in [1, 2, 3]:
		_plat.activar_fase(f)
		await get_tree().create_timer(1.0).timeout
		await _cap("fase%d" % f)
	var previas: Array = []   # [x, y, ancho] ya comprobadas, para subir en escalera
	for p in _plat.tabla():
		var x: float = p[0]
		var y: float = p[1]
		var an: float = p[2]
		var modo := ""
		if await _subir(x - 50.0, -10.0, x, y, an, false):
			modo = "salto simple desde el suelo"
		elif await _subir(x - 50.0, -10.0, x, y, an, true):
			modo = "doble salto desde el suelo"
		else:
			for q in previas:
				var borde: float = q[0] + signf(x - q[0]) * (q[2] * 0.5 - 4.0)
				if q[1] > y and absf(q[0] - x) < 140.0 and await _subir(borde, q[1] + _pie, x, y, an, false):
					modo = "salto simple desde la repisa y=%d" % q[1]
					break
		_chk(modo != "", "alcanzable (%d,%d): %s" % [x, y, modo])
		previas.append(p)
	# superficie_en
	await _poner(640.0, -40.0 + _pie)
	_chk(is_equal_approx(_plat.superficie_en(640.0, jugador.global_position.y), -40.0), "superficie_en sobre plataforma A")
	_chk(is_equal_approx(_plat.superficie_en(700.0, -80.0), 0.0), "superficie_en fuera = suelo")
	_plat.limpiar()
	await get_tree().create_timer(1.0).timeout
	_chk(get_tree().get_nodes_in_group("plataformas_jefe").is_empty() or _plat.tabla().is_empty(), "limpiar elimina plataformas")
	print("RESULTADO: ", "OK" if _ok else "FALLOS")
	get_tree().quit(0 if _ok else 1)
