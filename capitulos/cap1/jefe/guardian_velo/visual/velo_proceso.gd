class_name VeloProceso
extends VeloModulo
## Bucle visual del Guardián: orientación hacia Vespera, frames del idle, capas, astillas y puntos.

var t := 0.0
var anim_t := 0.0
var frame_idx := 0
var modo_brazo := false
var sprites: VeloSprites
var astillas: VeloAstillas
var particulas: VeloParticulas
var overlay: VeloOverlay


func _init(dueno: GuardianVelo) -> void:
	super(dueno)
	sprites = VeloSprites.new(dueno)
	astillas = VeloAstillas.new(dueno)
	particulas = VeloParticulas.new(dueno)
	overlay = VeloOverlay.new(dueno)


func preparar() -> void:
	j.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprites.preparar()
	astillas.crear()
	sprites.preparar_animado()
	particulas.preparar()
	j._overlay.draw.connect(overlay.dibujar)
	sprites.aplicar_frame()


func procesar(delta: float) -> void:
	t += delta
	if j.jugador and is_instance_valid(j.jugador) and not j._desintegrando:   # orientación hacia el jugador
		var dx := j.jugador.global_position.x - j.global_position.x
		if absf(dx) > 24.0:
			j._lado = signf(dx)
	j._lado_suave = j._lado if absf(j._lado_suave - j._lado) < 0.01 else lerpf(j._lado_suave, j._lado, clampf(delta * 6.0, 0.0, 1.0))
	anim_t += delta   # animación por frames
	if anim_t >= 0.11 and not modo_brazo:
		anim_t = 0.0
		frame_idx = (frame_idx + 1) % VeloConst.FRAMES_IDLE.size()
	sprites.aplicar_frame()
	j._nucleo.position = Vector2(0, -60)
	j._capa1.position = Vector2(sin(t * 1.3) * 6.0 - 4.0 * -j._lado_suave, -66.0 + cos(t * 1.1) * 4.0)
	j._capa2.position = Vector2(cos(t * 0.9) * 9.0 + 6.0 * -j._lado_suave, -70.0 + sin(t * 0.8) * 5.0)
	var pulso := 0.55 + 0.25 * sin(t * 2.2) + j._energia * 0.2
	j._aura.modulate.a = clampf(pulso, 0.0, 1.0) * j._aura_k
	for m in j._mats:
		m.set_shader_parameter("energia", j._energia)
	astillas.mover(delta)
	_mover_puntos(delta)
	j._overlay.queue_redraw()


func _mover_puntos(delta: float) -> void:
	for i in j._vivos.size():
		var p := j._vivos[i]
		if not is_instance_valid(p) or p.muerto:
			continue
		var o: Vector2 = p.get_meta("offset")
		var dest := Vector2(o.x * j._lado_suave, o.y + sin(t * 1.7 + i * 2.0) * 3.0)
		p.position = p.position.lerp(dest, clampf(delta * 5.0, 0.0, 1.0))
