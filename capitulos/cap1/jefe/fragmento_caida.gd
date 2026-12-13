class_name FragmentoCaida
extends Area2D
## Fragmento de realidad que cae: marcador en el suelo, caída rápida e impacto.
## Origen del nodo = punto de impacto en el suelo.

const PLATA := Color("#C9D3E0")
const VIOLETA := Color("#8C6BE0")
const INDIGO := Color("#2A1B6A")
const LAVANDA := Color("#CDBBFF")

var dano := 12.0
var aviso := 0.8
var _t := 0.0
var _estado := 0 # 0 aviso, 1 caída, 2 impacto
var _caida_y := -260.0
var _golpeo := false
var _rot := 0.0
var _fragmentos: Array = []

func configurar(aviso_s: float, dano_c: float) -> void:
	aviso = aviso_s
	dano = dano_c

var _cuerpos: Array = [] # cuerpos solapados (por señales: get_overlapping_bodies falla con monitoring recién cambiado)

func _ready() -> void:
	monitoring = false
	body_entered.connect(func(b: Node2D): _cuerpos.append(b))
	body_exited.connect(func(b: Node2D): _cuerpos.erase(b))
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rot = randf() * TAU

func _physics_process(delta: float) -> void:
	_t += delta
	match _estado:
		0:
			if _t >= aviso:
				_estado = 1
				_t = 0.0
		1:
			_caida_y = lerpf(-260.0, 0.0, clampf(_t / 0.13, 0.0, 1.0))
			if _t >= 0.13:
				_estado = 2
				_t = 0.0
				_caida_y = 0.0
				set_deferred("monitoring", true)
				for i in 7:
					_fragmentos.append({"v": Vector2(randf_range(-70, 70), randf_range(-110, -40)), "p": Vector2.ZERO})
		2:
			if not _golpeo:
				for b in _cuerpos:
					if is_instance_valid(b) and b.is_in_group("player") and b.has_method("recibir_dano"):
						_golpeo = true
						b.recibir_dano(dano, global_position)
						break
			if _t > 0.15:
				set_deferred("monitoring", false)
			for f in _fragmentos:
				f["v"].y += 420.0 * delta
				f["p"] += f["v"] * delta
				f["p"].y = minf(f["p"].y, 0.0)
			if _t >= 0.6:
				queue_free()
	queue_redraw()

func _cristal(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0, -s * 1.6).rotated(_rot * 0.1), c + Vector2(s * 0.7, -s * 0.2), c + Vector2(s * 0.35, s * 0.9),
		c + Vector2(-s * 0.35, s * 0.9), c + Vector2(-s * 0.7, -s * 0.2)])
	PixelDibujo.poligono(self, pts, col)
	PixelDibujo.polilinea(self, PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[0]]), PLATA)

const ROJO := Color("#FF5A6E")

func _draw() -> void:
	match _estado:
		0:
			var p := clampf(_t / aviso, 0.0, 1.0)
			var parp := 0.5 + 0.5 * sin(_t * 30.0)
			var r := 16.0
			PixelDibujo.disco(self, Vector2(0, -1), r, Color(ROJO.r, ROJO.g, ROJO.b, 0.2 + 0.3 * p))
			PixelDibujo.anillo(self, Vector2(0, -1), r, Color(ROJO.r, ROJO.g, ROJO.b, 0.7 + 0.3 * parp))
			PixelDibujo.anillo(self, Vector2(0, -1), maxf(r * (1.0 - p), 2.0), Color(1.0, 0.85, 0.87))
			draw_string(ThemeDB.fallback_font, Vector2(-4, -22.0 - 34.0 * p), "!", HORIZONTAL_ALIGNMENT_CENTER, 8.0, 16, Color(1.0, 0.85, 0.87, 0.6 + 0.4 * parp))
			PixelDibujo.linea(self, Vector2(0, -2), Vector2(0, -2 - 34.0 * p), Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.7))
		1:
			draw_rect(Rect2(-2.0, _caida_y - 40.0, 4.0, 40.0), Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.85))
			_cristal(Vector2(0, _caida_y - 10.0), 8.0, VIOLETA)
		2:
			var k := clampf(_t / 0.6, 0.0, 1.0)
			PixelDibujo.arco(self, Vector2(0, -1), 10.0 + 34.0 * k, PI, TAU, Color(PLATA.r, PLATA.g, PLATA.b, 1.0 - k), 1)
			PixelDibujo.disco(self, Vector2(0, -2), 14.0 * (1.0 - k), Color(LAVANDA.r, LAVANDA.g, LAVANDA.b, 0.7 * (1.0 - k)))
			for f in _fragmentos:
				draw_rect(Rect2(f["p"] - Vector2(1.5, 1.5), Vector2(3, 3)), Color(PLATA.r, PLATA.g, PLATA.b, 1.0 - k))
