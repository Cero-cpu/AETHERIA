extends Node
## Autoload «Audio»: musica con crossfade, SFX con pool, ambiente en capas y volumenes por bus.
##   Audio.musica("cabana", 1.0)      Audio.parar_musica(1.0)
##   Audio.sfx("salto", 0.0, 0.05)    Audio.ambiente(["bosque", "viento"])   Audio.ambiente("")
##   Audio.set_volumen("Music", 0.8)  (0..1, se guarda en user://audio.cfg)
## Los archivos viven en assets/audio/{musica,sfx,ambiente}/<nombre>.ogg

const RUTA := "res://assets/audio/"
const BUSES := ["Music", "SFX", "Ambience", "UI"]
const GUARDADO := "user://audio.cfg"
const POOL_SFX := 12
const SILENCIO_DB := -60.0
const DUCK_DIALOGO_DB := -6.0

## Pistas con bucle que arrancan con intro: nombre -> segundo donde empieza el bucle.
const LOOP_OFFSET := {"jefe": 26.48}
## Pistas que no se repiten (jingles).
const SIN_BUCLE := ["victoria"]
## Variantes: sfx("paso_hierba") elige una al azar de paso_hierba_1..N.
const VARIANTES := {"paso_hierba": 3, "paso_madera": 3}
const SFX_PRECARGA := [
	"salto", "aterrizaje", "dash", "ataque_basico", "hechizo", "hechizo_impacto", "habilidad",
	"sello_astral", "golpe_recibido", "muerte", "recoger_ingrediente", "interactuar", "abrir",
	"puerta_abrir", "puerta_cerrar", "ui_clic", "ui_hover", "ui_atras", "jefe_rugido",
	"jefe_impacto", "jefe_onda", "jefe_derrotado",
	"paso_hierba_1", "paso_hierba_2", "paso_hierba_3", "paso_madera_1", "paso_madera_2", "paso_madera_3",
]

## Superficie para los pasos: "hierba" o "madera" (la fija cada director de escena).
var superficie := "hierba"

var _cache := {}
var _musica_a: AudioStreamPlayer
var _musica_b: AudioStreamPlayer
var _musica_activa: AudioStreamPlayer
var _musica_nombre := ""
var _tween_musica: Tween
var _pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _capas_ambiente := {}  # nombre -> AudioStreamPlayer
var _duck := 0.0  # dB aplicados a la musica durante dialogos
var _tween_duck: Tween
var _amp_musica: AudioEffectAmplify  # atenuación de transiciones (independiente del ducking y del volumen del usuario)
var _tween_atenuar: Tween
var _personajes: Array = []
var _estado_pj := {}  # instance_id -> {suelo, vy, paso}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_asegurar_buses()
	_cargar_volumenes()
	_musica_a = _nuevo_player("Music")
	_musica_b = _nuevo_player("Music")
	_musica_activa = _musica_a
	for i in POOL_SFX:
		_pool.append(_nuevo_player("SFX"))
	for n in SFX_PRECARGA:
		_cargar("sfx", n)
	DialogueManager.dialogue_started.connect(func(_r): _on_dialogo(true))
	DialogueManager.dialogue_finished.connect(func(): _on_dialogo(false))
	get_tree().node_added.connect(_on_nodo_nuevo)

# ---------------------------------------------------------------- musica

func musica(nombre: String, fade := 1.0) -> void:
	if nombre == _musica_nombre and _musica_activa.playing:
		return
	var stream := _cargar("musica", nombre)
	if stream == null:
		return
	_musica_nombre = nombre
	var entra := _musica_b if _musica_activa == _musica_a else _musica_a
	var sale := _musica_activa
	entra.stream = stream
	entra.volume_db = SILENCIO_DB if fade > 0.0 else _duck
	entra.play()
	_musica_activa = entra
	if _tween_musica:
		_tween_musica.kill()
	if fade <= 0.0:
		sale.stop()
		return
	_tween_musica = create_tween().set_parallel(true)
	_tween_musica.tween_property(entra, "volume_db", _duck, fade)
	if sale.playing:
		_tween_musica.tween_property(sale, "volume_db", SILENCIO_DB, fade)
		_tween_musica.chain().tween_callback(sale.stop)

func parar_musica(fade := 1.0) -> void:
	_musica_nombre = ""
	if _tween_musica:
		_tween_musica.kill()
	var p := _musica_activa
	if fade <= 0.0 or not p.playing:
		_musica_a.stop()
		_musica_b.stop()
		return
	_tween_musica = create_tween().set_parallel(true)
	for pl in [_musica_a, _musica_b]:
		if pl.playing:
			_tween_musica.tween_property(pl, "volume_db", SILENCIO_DB, fade)
	_tween_musica.chain().tween_callback(func(): _musica_a.stop(); _musica_b.stop())

## Baja (db < 0) o devuelve (0) el nivel de la música con una rampa; no toca SFX ni ambiente.
## Lo usa SceneManager en las transiciones: atenuar_musica(-10.0, 0.3) ... atenuar_musica(0.0, 0.5)
func atenuar_musica(db: float, dur := 0.4) -> void:
	if _amp_musica == null:
		return
	if _tween_atenuar:
		_tween_atenuar.kill()
	if dur <= 0.0:
		_amp_musica.volume_db = db
		return
	_tween_atenuar = create_tween()
	_tween_atenuar.tween_property(_amp_musica, "volume_db", db, dur).set_trans(Tween.TRANS_SINE)

func musica_actual() -> String:
	return _musica_nombre if _musica_activa.playing else ""

func hay_musica() -> bool:
	return _musica_activa.playing

# ---------------------------------------------------------------- sfx

func sfx(nombre: String, volumen_db := 0.0, pitch_var := 0.05) -> void:
	if VARIANTES.has(nombre):
		nombre = "%s_%d" % [nombre, randi_range(1, VARIANTES[nombre])]
	var stream := _cargar("sfx", nombre)
	if stream == null:
		return
	var p := _pool[_pool_i]
	for i in _pool.size():  # primero uno libre; si no, rotar
		var c := _pool[(_pool_i + i) % _pool.size()]
		if not c.playing:
			p = c
			break
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = stream
	p.bus = "UI" if nombre.begins_with("ui_") else "SFX"
	p.volume_db = volumen_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()

# ---------------------------------------------------------------- ambiente

## Una capa (String), varias (Array) o "" / [] para silenciar. Las capas que ya suenan no se reinician.
func ambiente(nombre: Variant, fade := 1.5) -> void:
	var quiero: Array = []
	if nombre is Array:
		quiero = nombre
	elif String(nombre) != "":
		quiero = [String(nombre)]
	for n in _capas_ambiente.keys():
		if not quiero.has(n):
			var viejo: AudioStreamPlayer = _capas_ambiente[n]
			_capas_ambiente.erase(n)
			var t := create_tween()
			t.tween_property(viejo, "volume_db", SILENCIO_DB, fade)
			t.tween_callback(viejo.queue_free)
	for n in quiero:
		if _capas_ambiente.has(n):
			continue
		var s := _cargar("ambiente", n)
		if s == null:
			continue
		var p := _nuevo_player("Ambience")
		p.stream = s
		p.volume_db = SILENCIO_DB
		p.play()
		_capas_ambiente[n] = p
		create_tween().tween_property(p, "volume_db", 0.0, fade)

# ---------------------------------------------------------------- volumenes

## bus: "Master", "Music", "SFX", "Ambience" o "UI"; valor lineal 0..1.
func set_volumen(bus: String, valor: float, guardar := true) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	valor = clampf(valor, 0.0, 1.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(valor) if valor > 0.001 else -80.0)
	AudioServer.set_bus_mute(i, valor <= 0.001)
	if guardar:
		var cfg := ConfigFile.new()
		cfg.load(GUARDADO)
		cfg.set_value("volumen", bus, valor)
		cfg.save(GUARDADO)

func get_volumen(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i < 0 or AudioServer.is_bus_mute(i):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(i))

func _cargar_volumenes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(GUARDADO) != OK:
		return
	for b in ["Master"] + BUSES:
		if cfg.has_section_key("volumen", b):
			set_volumen(b, float(cfg.get_value("volumen", b)), false)

# ---------------------------------------------------------------- personajes (sfx automaticos)

## Llamado por PersonajeBase: salto, dash, ataque, habilidad, dano, muerte, aterrizaje y pasos.
func registrar_personaje(p: Node) -> void:
	if _personajes.has(p):
		return
	_personajes.append(p)
	_estado_pj[p.get_instance_id()] = {"suelo": true, "vy": 0.0, "paso": 0.0}
	p.accion_ejecutada.connect(_on_accion_pj)
	p.dano_recibido.connect(_on_dano_pj)
	p.personaje_murio.connect(sfx.bind("muerte", 0.0, 0.03))
	p.tree_exiting.connect(func():
		_personajes.erase(p)
		_estado_pj.erase(p.get_instance_id()))

func _on_accion_pj(accion: String) -> void:
	match accion:
		"salto": sfx("salto", -4.0)
		"dash": sfx("dash")
		"ataque_basico": sfx("ataque_basico", -2.0)
		"habilidad_1", "habilidad_definitiva": sfx("habilidad", -6.0)

func _on_dano_pj(_cant: float, vida: float) -> void:
	if vida > 0.0:
		sfx("golpe_recibido")

func _physics_process(delta: float) -> void:
	for p in _personajes:
		if not is_instance_valid(p) or p.get("is_dead"):
			continue
		var e: Dictionary = _estado_pj[p.get_instance_id()]
		var suelo: bool = p.is_on_floor()
		if suelo and not e.suelo and e.vy > 220.0:
			sfx("aterrizaje", -3.0)
		e.suelo = suelo
		e.vy = p.velocity.y
		var vx := absf(p.velocity.x)
		if suelo and vx > 40.0 and not p.get("is_dashing"):
			e.paso -= delta * clampf(vx / 200.0, 0.6, 1.6)
			if e.paso <= 0.0:
				e.paso = 0.34
				sfx("paso_" + superficie, -9.0, 0.1)
		else:
			e.paso = 0.08

# ---------------------------------------------------------------- internos

func _nuevo_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _cargar(carpeta: String, nombre: String) -> AudioStream:
	var clave := carpeta + "/" + nombre
	if _cache.has(clave):
		return _cache[clave]
	var ruta := "%s%s/%s.ogg" % [RUTA, carpeta, nombre]
	if not ResourceLoader.exists(ruta):
		push_warning("Audio: no existe " + ruta)
		_cache[clave] = null
		return null
	var s: AudioStream = load(ruta)
	if s is AudioStreamOggVorbis:
		var o := s as AudioStreamOggVorbis
		o.loop = carpeta != "sfx" and not (carpeta == "musica" and SIN_BUCLE.has(nombre))
		if carpeta == "musica" and LOOP_OFFSET.has(nombre):
			o.loop_offset = LOOP_OFFSET[nombre]
	_cache[clave] = s
	return s

func _asegurar_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	var im := AudioServer.get_bus_index("Music")
	if im >= 0:
		for k in AudioServer.get_bus_effect_count(im):
			if AudioServer.get_bus_effect(im, k) is AudioEffectAmplify:
				_amp_musica = AudioServer.get_bus_effect(im, k)
		if _amp_musica == null:
			_amp_musica = AudioEffectAmplify.new()
			AudioServer.add_bus_effect(im, _amp_musica)

func _on_dialogo(activo: bool) -> void:
	if _tween_duck:
		_tween_duck.kill()
	var destino := DUCK_DIALOGO_DB if activo else 0.0
	_tween_duck = create_tween()
	_tween_duck.tween_method(_aplicar_duck, _duck, destino, 0.4)

func _aplicar_duck(db: float) -> void:
	_duck = db
	if _musica_activa and _musica_activa.playing and not (_tween_musica and _tween_musica.is_running()):
		_musica_activa.volume_db = db

func _on_nodo_nuevo(n: Node) -> void:
	if n is BaseButton and not n.is_in_group("sin_sonido_ui"):
		var b := n as BaseButton
		b.pressed.connect(sfx.bind("ui_clic", 0.0, 0.02))
		b.mouse_entered.connect(func(): if not b.disabled: sfx("ui_hover", -6.0, 0.03))
