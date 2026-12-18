class_name PersonajeAnimacion
extends RefCounted
## Reproducción de animaciones de acción y de locomoción del PersonajeBase.

const ALTERNAS := {
	"ataquebasico1": "ataquebasico", "ataquebasico2": "ataquebasico", "fall": "jump",
	"walk": "run", "habilidad1": "definitiva", "hit": "idle",
}

var p: PersonajeBase


func _init(dueno: PersonajeBase) -> void:
	p = dueno


## Reproduce la animación (con alternativa si falta) y devuelve su duración.
func play_action(anim_name: String) -> float:
	var spr := p.animated_sprite
	if not spr or not spr.sprite_frames:
		return 0.3
	var frames := spr.sprite_frames
	var objetivo := anim_name
	if not frames.has_animation(objetivo):
		if ALTERNAS.has(objetivo) and frames.has_animation(ALTERNAS[objetivo]):
			objetivo = ALTERNAS[objetivo]
		if not frames.has_animation(objetivo):
			return 0.3
	var cantidad := frames.get_frame_count(objetivo)
	if cantidad <= 0:
		return 0.3
	var velocidad := frames.get_animation_speed(objetivo)
	if velocidad <= 0.0:
		velocidad = 10.0
	spr.play(objetivo)
	spr.set_frame_and_progress(0, 0.0)
	return float(cantidad) / velocidad


func actualizar(direction: float) -> void:
	if p.is_action_busy() or p.is_taunting or p.is_dead:
		return
	if not p.is_on_floor():
		if p.velocity.y < 0.0:
			if p.animated_sprite and not (p.animated_sprite.animation in ["jump", "dublejump", "doublejump"]):
				if not p.play_anim_if_exists("jump"):
					p.play_anim_if_exists("dublejump")
		elif not p.play_anim_if_exists("fall"):
			if not p.play_anim_if_exists("jump"):
				p.play_anim_if_exists("dublejump")
	elif direction != 0.0:
		if not p.play_anim_if_exists("walk"):
			p.play_anim_if_exists("run")
	else:
		p.play_anim_if_exists("idle")


func play_si_existe(anim_name: String) -> bool:
	var spr := p.animated_sprite
	if not spr:
		return false
	if spr.sprite_frames and spr.sprite_frames.has_animation(anim_name):
		if spr.animation != anim_name or not spr.is_playing():
			spr.play(anim_name)
		return true
	return false
