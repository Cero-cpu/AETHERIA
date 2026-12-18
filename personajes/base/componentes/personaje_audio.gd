class_name PersonajeAudio
extends RefCounted
## Sistema de sonidos del PersonajeBase: crea/configura el nodo y reproduce los eventos.

const SistemaSonidosScript = preload("res://personajes/base/componentes/sistema_sonidos_personaje.gd")

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


func inicializar() -> void:
	p.sistema_sonidos = p.get_node_or_null("SistemaSonidos")
	if not p.sistema_sonidos:
		p.sistema_sonidos = SistemaSonidosScript.new()
		p.sistema_sonidos.name = "SistemaSonidos"
		p.add_child(p.sistema_sonidos)
	p.sistema_sonidos.configurar(p.audio_bus, p.volumen_sonidos_db, p.variar_pitch, p.pitch_min, p.pitch_max)


func reproducir(stream: AudioStream, con_pitch_random: bool, offset_db: float) -> AudioStreamPlayer2D:
	if not is_instance_valid(p.sistema_sonidos):
		inicializar()
	if not p.sistema_sonidos or not stream:
		return null
	return p.sistema_sonidos.reproducir(stream, con_pitch_random, offset_db)


## Reproduce el sonido de un evento (si está asignado) y emite `sonido_reproducido`.
func evento(tipo: String, stream: AudioStream, con_pitch: bool) -> void:
	if stream:
		reproducir(stream, con_pitch, 0.0)
		p.sonido_reproducido.emit(tipo, stream)
