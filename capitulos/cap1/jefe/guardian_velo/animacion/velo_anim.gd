class_name VeloAnim
extends VeloModulo
## Animación por hojas del Guardián: carga, golpe y suelta de los ataques sobre el AnimatedSprite2D.

var meta := -1 ## frame de la animación de ataque en el que se detiene
var atk := "alzar" ## animación del ataque en curso
var frame_normal := -1 ## al llegar a este frame la animación vuelve a su velocidad normal


func idle() -> String:
	return "idle2" if j._forma == 2 else "idle"


func terminada() -> void:
	if j._sprite.animation in [&"derrota", &"pierde", &"despertar"]:
		return   # derrota se queda arrodillada; la transformación la encadena VeloTransformacion
	if String(j._sprite.animation) != idle():
		j._sprite.play(idle())


func frame_cambiado() -> void:
	var s := j._sprite
	if String(s.animation) != atk:
		return
	if meta >= 0 and s.get_playing_speed() > 0.0 and s.frame >= meta:
		s.frame = meta
		s.pause()
	elif frame_normal >= 0 and s.frame >= frame_normal:
		frame_normal = -1
		s.play(atk)   # misma animación: sigue desde este frame a velocidad normal


## Reproduce una animación simple (herida, derrota) y vuelve sola a idle; usa `respaldo` si no existe.
func animar(anim: String, respaldo := "") -> void:
	if j._sprite == null:
		return
	if not j._sprite.sprite_frames.has_animation(anim):
		anim = respaldo
	if anim == "" or not j._sprite.sprite_frames.has_animation(anim):
		return
	meta = -1
	frame_normal = -1
	j._sprite.play(anim)


## Carga: lleva la animación de ataque `anim` hasta su frame de carga en `dur` segundos y la mantiene ahí.
func cargar(dur: float, anim := "") -> void:
	if j._sprite == null:
		return
	if anim == "" or not j._sprite.sprite_frames.has_animation(anim):
		anim = "magia" if j._forma == 2 else "alzar"
	atk = anim
	var pico: int = VeloConst.ANIM_ATAQUE[anim][0]
	j._sprite.stop()
	meta = pico
	frame_normal = -1
	j._sprite.play(anim, (maxi(pico, 1) / _fps(anim)) / maxf(dur, 0.05))


## Golpe: llega al frame de impacto en `dur` segundos y sigue sola hasta el final a velocidad normal
## (la recuperación ya está dibujada); luego vuelve al idle de su forma.
func golpe(dur: float) -> void:
	if j._sprite == null or String(j._sprite.animation) != atk:
		return
	var impacto: int = VeloConst.ANIM_ATAQUE[atk][1]
	meta = -1
	frame_normal = impacto
	j._sprite.play(atk, (maxi(impacto - j._sprite.frame, 1) / _fps(atk)) / maxf(dur, 0.05))


## Vuelve a la pose de reposo: la animación termina hacia delante (alzar baja la guadaña).
func soltar(_dur: float) -> void:
	if j._sprite == null or String(j._sprite.animation) != atk:
		return
	meta = -1
	if not j._sprite.is_playing() or frame_normal >= 0:
		frame_normal = -1
		j._sprite.play(atk)


func _fps(anim: String) -> float:
	return maxf(j._sprite.sprite_frames.get_animation_speed(anim), 1.0)
