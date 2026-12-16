class_name FondoMistico
extends Control
## Fondo animado del menú principal: un abismo marino mágico en pixel art.
## Agua profunda en bandas tramadas (clara arriba, negra abajo), rayos de luz que bajan desde la superficie
## y se mecen, reflejos ondulantes arriba, esporas luminosas que suben, destellos desenfocados delante,
## y rocas con algas en silueta enmarcando los lados. Todo en rejilla de píxel (PX), filtro nearest.

const PX := 3.0
const TEX_ROCAS_LEJOS: Texture2D = preload("res://assets/menu/abismo/rocas_lejos.png")
const TEX_ROCAS_CERCA: Texture2D = preload("res://assets/menu/abismo/rocas_cerca.png")
const TEX_RUINA: Texture2D = preload("res://assets/menu/abismo/ruina.png")
const TEX_CORAL_A: Texture2D = preload("res://assets/menu/abismo/coral_a.png")
const TEX_CORAL_B: Texture2D = preload("res://assets/menu/abismo/coral_b.png")
const TEX_ALGA: Texture2D = preload("res://assets/menu/abismo/alga.png")
const TEX_BURBUJAS: Array[Texture2D] = [preload("res://assets/menu/abismo/burbuja_1.png"), preload("res://assets/menu/abismo/burbuja_2.png")]
const TEX_ALGAS_ALTAS: Array[Texture2D] = [preload("res://assets/menu/abismo/alga_alta_1.png"), preload("res://assets/menu/abismo/alga_alta_3.png"), preload("res://assets/menu/abismo/alga_alta_2.png"), preload("res://assets/menu/abismo/alga_alta_4.png")]
const TEX_HALO: Texture2D = preload("res://assets/cap1/efectos/halo_teal_128.png")
const TEX_HALO_V: Texture2D = preload("res://assets/cap1/efectos/halo_violeta_128.png")
static var _tex_mota: Texture2D

## Mota blanca de 2x2 (el color lo pone cada partícula).
static func _mota() -> Texture2D:
	if _tex_mota == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_tex_mota = ImageTexture.create_from_image(img)
	return _tex_mota

## De la superficie (arriba) al fondo (abajo)
const AGUA := [Color("#1F4468"), Color("#1A3A5E"), Color("#163052"), Color("#132746"), Color("#101F3B"),
	Color("#0D1830"), Color("#0A1226"), Color("#080D1D"), Color("#070F14"), Color("#050A0D")]
const C_ROCA := Color("#03050B")
const C_BORDE := Color("#1C3556")
const C_ALGA := Color("#08182A")

var _t := 0.0
var _rayos: Array = []        # [x_rel, ancho_rel, fase, inclinación]
var _perfil_izq := PackedFloat32Array()
var _perfil_der := PackedFloat32Array()
var _algas: Array = []        # [x_rel, alto_rel, fase, lado]
var _grandes: Array = []      # algas grandes: [x_rel, alto_rel, fase, lado, grosor]
var _medio: Node2D
var _frente: Node2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 6:
		_rayos.append([0.12 + 0.16 * i + rng.randf_range(-0.04, 0.04), rng.randf_range(0.03, 0.07), rng.randf() * TAU, rng.randf_range(0.10, 0.22)])
	_perfil_izq = _perfil(rng, 0.30)
	_perfil_der = _perfil(rng, 0.26)
	for i in 14:
		var lado := -1 if i % 2 == 0 else 1
		_algas.append([rng.randf_range(0.01, 0.2), rng.randf_range(0.12, 0.3), rng.randf() * TAU, lado])
	for i in 6:
		var lado := -1 if i < 3 else 1
		_grandes.append([0.015 + (i % 3) * 0.045 + rng.randf_range(0.0, 0.02), rng.randf_range(0.5, 0.85), rng.randf() * TAU, lado, 4 if i % 3 == 0 else 3])
	# luz difusa que entra por la superficie (suave, sin píxel)
	var luz := TextureRect.new()
	luz.name = "LuzSuperficie"
	luz.texture = TEX_HALO
	luz.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	luz.stretch_mode = TextureRect.STRETCH_SCALE
	luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	luz.material = _aditivo()
	luz.modulate = Color(0.5, 0.75, 0.95, 0.22)
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(luz)
	# rocas del abismo (CC0, ansimuz, recoloreadas; ver assets/menu/abismo/LICENCIA.txt)
	_roca("Ruina", TEX_RUINA, false, Color(1, 1, 1, 0.38))
	_roca("RocasLejos", TEX_ROCAS_LEJOS, false, Color(1, 1, 1, 0.42))
	_roca("RocaIzq", TEX_ROCAS_CERCA, true, Color.WHITE)    # espejada: su masa grande queda en el borde izquierdo
	_roca("RocaDer", TEX_ROCAS_CERCA, false, Color.WHITE)
	# corales y algas medianas sobre las rocas (se mecen con skew)
	_medio = Node2D.new()
	_medio.name = "Medio"
	_medio.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_medio)
	for d in [[TEX_CORAL_A, 0.05, false], [TEX_ALGA, 0.11, false], [TEX_CORAL_B, 0.16, true], [TEX_ALGA, 0.2, true],
			[TEX_CORAL_B, 0.83, false], [TEX_ALGA, 0.88, false], [TEX_CORAL_A, 0.94, true], [TEX_ALGA, 0.79, true]]:
		var sp := Sprite2D.new()
		sp.texture = d[0]
		sp.centered = false
		sp.offset = Vector2(-d[0].get_width() * 0.5, -d[0].get_height())
		sp.flip_h = d[2]
		sp.set_meta("x", d[1])
		sp.set_meta("fase", randf() * TAU)
		sp.set_meta("mece", d[0] == TEX_ALGA)
		_medio.add_child(sp)
	# algas grandes en primer plano (dibujadas): enmarcan las esquinas
	# algas altas en primer plano (CC0, Reactorcore, en silueta): enmarcan las esquinas
	_frente = Node2D.new()
	_frente.name = "AlgasGrandes"
	_frente.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_frente)
	for i in _grandes.size():
		var sp := Sprite2D.new()
		sp.texture = TEX_ALGAS_ALTAS[i % TEX_ALGAS_ALTAS.size()]
		sp.centered = false
		sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height())
		sp.flip_h = i % 2 == 1
		_frente.add_child(sp)
	_particulas()

func _roca(nombre: String, tex: Texture2D, espejo: bool, tinte: Color) -> void:
	var r := TextureRect.new()
	r.name = nombre
	r.texture = tex
	r.flip_h = espejo
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.modulate = tinte
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)

## Perfil de roca: alturas (0..1 del alto) por columna, más alto en el borde exterior.
## El último valor guardado es el ancho relativo de la roca.
func _perfil(rng: RandomNumberGenerator, ancho_rel: float) -> PackedFloat32Array:
	var n := 64
	var p := PackedFloat32Array()
	var ruido := FastNoiseLite.new()
	ruido.seed = rng.randi()
	ruido.frequency = 0.09
	for i in n:
		var t := float(i) / (n - 1)          # 0 = borde exterior, 1 = interior
		var base := lerpf(0.78, 0.05, pow(t, 0.7))
		p.append(clampf(base + ruido.get_noise_1d(i) * 0.12 + (0.1 if i % 9 == 0 and t < 0.6 else 0.0), 0.0, 0.95))
	p.append(ancho_rel)
	return p

func _particulas() -> void:
	# esporas: puntitos que suben despacio con vaivén, parpadeando
	var esp := CPUParticles2D.new()
	esp.name = "Esporas"
	esp.texture = _mota()
	esp.amount = 150
	esp.lifetime = 14.0
	esp.preprocess = 14.0
	esp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	esp.direction = Vector2(0, -1)
	esp.spread = 12.0
	esp.gravity = Vector2.ZERO
	esp.initial_velocity_min = 8.0
	esp.initial_velocity_max = 26.0
	esp.tangential_accel_min = -3.0
	esp.tangential_accel_max = 3.0
	esp.scale_amount_min = 1.0
	esp.scale_amount_max = 2.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 0.42, 0.6, 0.85, 1.0])
	g.colors = PackedColorArray([Color(0.7, 0.95, 1, 0), Color(0.75, 0.95, 1, 0.95), Color(0.6, 0.85, 1, 0.35), Color(0.85, 0.97, 1, 1), Color(0.6, 0.8, 1, 0.4), Color(0.8, 0.9, 1, 0.8), Color(0.7, 0.9, 1, 0)])
	esp.color_ramp = g
	esp.material = _aditivo()
	esp.amount = 45   # quedan pocas motas: plancton fino detrás de las burbujas
	add_child(esp)
	# burbujas (arte CC0 de secondTuesday, recoloreado): suben con vaivén y se desvanecen arriba
	for k in TEX_BURBUJAS.size():
		var bu := CPUParticles2D.new()
		bu.name = "Burbujas%d" % k
		bu.texture = TEX_BURBUJAS[k]
		bu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bu.amount = 16 if k == 0 else 8
		bu.lifetime = 11.0
		bu.preprocess = 11.0
		bu.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		bu.direction = Vector2(0, -1)
		bu.spread = 6.0
		bu.gravity = Vector2(0, -6)
		bu.initial_velocity_min = 22.0
		bu.initial_velocity_max = 48.0
		bu.tangential_accel_min = -6.0
		bu.tangential_accel_max = 6.0
		bu.scale_amount_min = 1.0 if k == 0 else 2.0
		bu.scale_amount_max = bu.scale_amount_min
		var gb := Gradient.new()
		gb.offsets = PackedFloat32Array([0.0, 0.1, 0.75, 1.0])
		gb.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
		bu.color_ramp = gb
		add_child(bu)
	# luces grandes desenfocadas delante (bokeh): pocas, lentas y muy suaves
	for k in 2:
		var bk := CPUParticles2D.new()
		bk.name = "Bokeh%d" % k
		bk.texture = TEX_HALO if k == 0 else TEX_HALO_V
		bk.amount = 6
		bk.lifetime = 18.0
		bk.preprocess = 18.0
		bk.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		bk.direction = Vector2(0.1, -1)
		bk.spread = 25.0
		bk.gravity = Vector2.ZERO
		bk.initial_velocity_min = 4.0
		bk.initial_velocity_max = 12.0
		bk.scale_amount_min = 0.4
		bk.scale_amount_max = 1.1
		var g2 := Gradient.new()
		g2.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		g2.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		bk.color_ramp = g2
		bk.material = _aditivo()
		bk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(bk)
	# polvo fino que cae desde la luz (muy tenue)
	var polvo := CPUParticles2D.new()
	polvo.name = "Polvo"
	polvo.texture = _mota()
	polvo.amount = 40
	polvo.lifetime = 16.0
	polvo.preprocess = 16.0
	polvo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	polvo.direction = Vector2(0.15, 1)
	polvo.spread = 10.0
	polvo.gravity = Vector2.ZERO
	polvo.initial_velocity_min = 5.0
	polvo.initial_velocity_max = 10.0
	polvo.color = Color(0.7, 0.85, 1.0, 0.35)
	add_child(polvo)
	resized.connect(_colocar)
	_colocar.call_deferred()

func _aditivo() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

func _colocar() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0:
		return
	# lejos: cruza toda la pantalla por la mitad baja; cerca: enmarca los lados (más grande)
	var k_l := maxf(1.0, ceilf(w / 960.0))
	var lejos := get_node("RocasLejos") as TextureRect
	lejos.size = Vector2(960, 512) * k_l
	lejos.position = Vector2(roundf((w - lejos.size.x) * 0.5), roundf(h - lejos.size.y * 0.5))
	var luz := get_node("LuzSuperficie") as TextureRect
	luz.size = Vector2(w * 1.1, h * 1.1)
	luz.position = Vector2(w * 0.5 - luz.size.x * 0.5, -luz.size.y * 0.55)
	var ruina := get_node("Ruina") as TextureRect
	ruina.size = TEX_RUINA.get_size() * k_l * 1.5
	ruina.position = Vector2(roundf(w * 0.6), roundf(h - ruina.size.y * 0.78))
	var k_m := maxf(2.0, roundf(h / 260.0))
	for sp in _medio.get_children():
		sp.scale = Vector2(k_m, k_m)
		sp.position = Vector2(roundf(w * float(sp.get_meta("x"))), h)
	for i in _frente.get_child_count():
		var a: Array = _grandes[i]
		var sp := _frente.get_child(i) as Sprite2D
		var k := maxf(2.0, roundf(float(a[1]) * h / sp.texture.get_height()))
		sp.scale = Vector2(k, k)
		var x: float = float(a[0]) * w if int(a[3]) < 0 else w - float(a[0]) * w
		sp.position = Vector2(roundf(x), h + 4)
	var k_c := maxf(1.0, roundf(h / 450.0))
	for lado in ["RocaIzq", "RocaDer"]:
		var rc := get_node(lado) as TextureRect
		rc.size = Vector2(960, 512) * k_c
		var y := roundf(h - rc.size.y * 0.95)
		# solo asoma la parte exterior de la hoja: enmarca sin tapar el centro
		var asoma := w * 0.2
		rc.position = Vector2(asoma - rc.size.x, y) if lado == "RocaIzq" else Vector2(w - asoma, y)
	var esp := get_node("Esporas") as CPUParticles2D
	esp.position = Vector2(w * 0.5, h * 0.75)
	esp.emission_rect_extents = Vector2(w * 0.5, h * 0.3)
	for k in TEX_BURBUJAS.size():
		var bu := get_node("Burbujas%d" % k) as CPUParticles2D
		bu.position = Vector2(w * 0.5, h + 20)
		bu.emission_rect_extents = Vector2(w * 0.48, 10)
	for k in 2:
		var bk := get_node("Bokeh%d" % k) as CPUParticles2D
		bk.position = Vector2(w * 0.5, h * 0.9)
		bk.emission_rect_extents = Vector2(w * 0.6, h * 0.5)
	var polvo := get_node("Polvo") as CPUParticles2D
	polvo.position = Vector2(w * 0.45, -10)
	polvo.emission_rect_extents = Vector2(w * 0.5, 10)
	if w > 0.0:   # recolocadas: se reinician para que el pre-proceso ya llene la pantalla
		for n in get_children():
			if n is CPUParticles2D:
				(n as CPUParticles2D).restart()

func _process(delta: float) -> void:
	_t += delta
	if _medio:
		for sp in _medio.get_children():
			if sp.get_meta("mece"):
				sp.skew = sin(_t * 0.9 + float(sp.get_meta("fase"))) * 0.18
	if _frente:
		for i in _frente.get_child_count():
			var a: Array = _grandes[i]
			(_frente.get_child(i) as Sprite2D).skew = sin(_t * 0.6 + float(a[2])) * 0.12
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	_agua(w, h)
	_reflejos(w)
	_rayos_luz(w, h)
	_vineta(w, h)

## Agua: degradado continuo de la superficie (arriba) al fondo, sin bandas.
func _agua(w: float, h: float) -> void:
	var n := AGUA.size()
	for i in n - 1:
		var y0 := h * pow(float(i) / (n - 1), 1.15)
		var y1 := h * pow(float(i + 1) / (n - 1), 1.15)
		draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
			PackedColorArray([AGUA[i], AGUA[i], AGUA[i + 1], AGUA[i + 1]]))

## Reflejos de la superficie: trazos cortos que ondulan arriba del todo.
func _reflejos(w: float) -> void:
	var filas := 6
	for f in filas:
		var y := PX * 2 + f * PX * 4
		var a := 0.2 * (1.0 - float(f) / filas)
		var x := 0.0
		while x < w:
			var v := sin(x * 0.018 + _t * 1.4 + f * 1.7) + sin(x * 0.041 - _t * 0.9)
			if v > 0.9:
				draw_rect(Rect2(floorf(x / PX) * PX, y, PX * 3, PX), Color(0.75, 0.92, 1.0, a))
			x += PX * 3

## Rayos de luz desde la superficie: haces inclinados, suaves (varias capas) y que se mecen.
func _rayos_luz(w: float, h: float) -> void:
	for r in _rayos:
		var vaiven := sin(_t * 0.35 + r[2]) * w * 0.02
		var x0: float = r[0] * w + vaiven
		var ancho: float = r[1] * w
		var incl: float = r[3] * h
		var largo := h * 0.95
		var inten := 0.5 + 0.5 * sin(_t * 0.6 + r[2] * 2.0)
		for capa in 4:
			var k := 1.0 - capa * 0.22
			var a := (0.022 + 0.018 * inten) * (1.0 + capa * 0.6)
			var ai := x0 - ancho * 0.5 * k
			var ad := x0 + ancho * 0.5 * k
			var pts := PackedVector2Array([Vector2(ai, 0), Vector2(ad, 0),
				Vector2(ad + incl + ancho * 0.9 * k, largo), Vector2(ai + incl - ancho * 0.2 * k, largo)])
			var cols := PackedColorArray([Color(0.65, 0.88, 1.0, a), Color(0.65, 0.88, 1.0, a), Color(0.55, 0.75, 1.0, 0.0), Color(0.55, 0.75, 1.0, 0.0)])
			draw_polygon(pts, cols)

## Roca en silueta desde un lado, en columnas de PX, con borde iluminado por el agua.
func _rocas(w: float, h: float, perfil: PackedFloat32Array, derecha: bool) -> void:
	var n := perfil.size() - 1
	var ancho := w * perfil[n]
	var col_w := maxf(PX, floorf(ancho / n / PX) * PX)
	for i in n:
		var alto := floorf(perfil[i] * h / PX) * PX
		var x := i * col_w if not derecha else w - (i + 1) * col_w
		var y := h - alto
		draw_rect(Rect2(x, y, col_w, alto), C_ROCA)
		draw_rect(Rect2(x, y, col_w, PX), C_BORDE)
		var sig := perfil[mini(i + 1, n - 1)]
		if perfil[i] > sig + 0.01:   # arista que mira al centro
			var xa := x + col_w - PX if not derecha else x
			draw_rect(Rect2(xa, y, PX, floorf((perfil[i] - sig) * h / PX) * PX), Color(C_BORDE, 0.8))

## Algas que se mecen desde el fondo, junto a las rocas.
func _algas_dibujar(w: float, h: float) -> void:
	for a in _algas:
		var lado: int = a[3]
		var base_x: float = (a[0] * w) if lado < 0 else w - a[0] * w
		var alto: float = a[1] * h
		var segs := int(alto / PX)
		for s in segs:
			var t := float(s) / segs
			var dx := sin(_t * 0.8 + a[2] + t * 3.0) * t * 14.0
			var p := (Vector2(base_x + dx, h - s * PX) / PX).floor() * PX
			draw_rect(Rect2(p, Vector2(PX * (2 if t < 0.7 else 1), PX)), C_ALGA)
			if s % 7 == 3:
				draw_rect(Rect2(p + Vector2(PX * (1 if s % 14 == 3 else -2), 0), Vector2(PX * 2, PX)), C_ALGA)

## Oscurece abajo y a los lados para centrar la mirada.
func _vineta(w: float, h: float) -> void:
	for i in 10:
		var m := float(i) * PX * 4.0
		var f := 1.0 - i / 10.0
		draw_rect(Rect2(0, h - m - PX * 4.0, w, PX * 4.0), Color(0, 0, 0, 0.12 * f))
		draw_rect(Rect2(m, 0, PX * 4.0, h), Color(0, 0, 0, 0.06 * f))
		draw_rect(Rect2(w - m - PX * 4.0, 0, PX * 4.0, h), Color(0, 0, 0, 0.06 * f))
