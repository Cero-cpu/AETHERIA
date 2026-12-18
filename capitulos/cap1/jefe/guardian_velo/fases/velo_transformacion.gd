class_name VeloTransformacion
extends VeloModulo
## Transformación a la forma mágica (animaciones de «Angel boss.zip», enteras y en orden):
## 1) "despertar": clava la guadaña, abre el círculo mágico, le brotan alas de plumas y se eleva.
## 2) destello que oculta el corte y "pierde": el poder la quiebra, cae de rodillas, suelta el arma y se
##    levanta sin ella, ya en la pose de idle2 (forma mágica).


func transformar(g: int) -> void:
	if j._sprite == null:
		j._forma = 2
		return
	var fx := j.efectos
	Audio.sfx("hechizo_impacto")
	fx.sacudir(4.0, 0.4)
	fx.flash(0.5)
	j.anim.animar("despertar")
	await _esperar_frame(7, g)       # la guadaña toca el suelo: círculo mágico
	if not valido(g): return
	Audio.sfx("hechizo_impacto")
	fx.sacudir(5.0, 0.5)
	fx.energia_pulso(0.9)
	await _esperar_frame(12, g)      # brotan las alas
	if not valido(g): return
	Audio.sfx("jefe_rugido")
	fx.flash(0.7)
	fx.sacudir(6.0, 0.8)
	fx.energia_pulso(1.4)
	var s0 := j._aura.scale
	var ta := j.create_tween()
	ta.tween_property(j._aura, "scale", s0 * 1.9, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ta.tween_property(j._aura, "scale", s0, 0.9).set_trans(Tween.TRANS_SINE)
	if j._sprite.animation == &"despertar" and j._sprite.is_playing():
		await j._sprite.animation_finished
	if not valido(g): return
	fx.flash(1.0)                    # tapa el paso de la pose elevada a la de pie
	j.anim.animar("pierde")
	await j._sprite.animation_finished
	if not valido(g): return
	j._forma = 2
	j._sprite.play("idle2")


## Espera a que la animación actual llegue al frame `f` (o termine / cambie).
func _esperar_frame(f: int, g: int) -> void:
	var anim := j._sprite.animation
	while valido(g) and j._sprite.animation == anim and j._sprite.is_playing() and j._sprite.frame < f:
		await j.get_tree().process_frame
