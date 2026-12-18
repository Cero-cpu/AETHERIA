class_name VeloSprites
extends VeloModulo
## Sprites del Guardián: capas con shader (diseño viejo), AnimatedSprite2D de la jefa y su frame/flip.


func preparar() -> void:
	var tex := j._nucleo.texture
	var params := [
		[j._nucleo, Color("#12093A"), Color("#6B4FC0"), 1.0, 0.12, 2.0],
		[j._capa1, Color("#0B0626"), Color("#4A36A0"), 0.30, 0.25, 4.0],
		[j._capa2, Color("#1B1250"), Color("#9B86E8"), 0.16, 0.3, 6.0],
	]
	for p in params:
		var s: Sprite2D = p[0]
		s.texture = tex
		s.hframes = 10
		s.vframes = 10
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = VeloConst.SHADER
		m.set_shader_parameter("c_sombra", p[1])
		m.set_shader_parameter("c_violeta", p[2])
		m.set_shader_parameter("alfa_capa", p[3])
		m.set_shader_parameter("glitch", p[4])
		m.set_shader_parameter("aberracion_px", p[5])
		m.set_shader_parameter("desintegrar", 0.0)
		m.set_shader_parameter("destello", 0.0)
		m.set_shader_parameter("energia", 0.0)
		s.material = m
		j._mats.append(m)
	j._capa1.scale = Vector2(3.35, 3.35)
	j._capa2.scale = Vector2(3.8, 3.8)
	var mat_aura := CanvasItemMaterial.new()
	mat_aura.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	j._aura.material = mat_aura
	j._aura.modulate = Color(0.85, 0.8, 0.9, 0.55)   # halo perla, como ella
	j._aura.scale = Vector2(4.2, 4.2)
	j._aura.position = Vector2(0, VeloConst.CENTRO_Y)


## Diseño nuevo: oculta el golem viejo (capas y astillas) y deja el AnimatedSprite2D como cuerpo del jefe.
func preparar_animado() -> void:
	var s := j._sprite
	if s == null or s.sprite_frames == null:
		return
	for n in [j._nucleo, j._capa1, j._capa2, j._astillas]:
		n.visible = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.animation_changed.connect(ajustar)
	s.animation_finished.connect(j.anim.terminada)
	s.frame_changed.connect(j.anim.frame_cambiado)
	s.play("idle")
	ajustar()


func ajustar() -> void:
	var k: float = j.escala_jefe * VeloConst.ESC_ANGEL
	j._sprite.scale = Vector2(k, k)
	j._sprite.position = Vector2(0.0, -VeloConst.PIES_ANGEL * k)   # pies en el origen


func aplicar_frame() -> void:
	var pr := j.proceso
	var brazo: Array = VeloConst.FRAMES_BRAZO
	var reposo: Array = VeloConst.FRAMES_IDLE
	var f: int = brazo[mini(pr.frame_idx, brazo.size() - 1)] if pr.modo_brazo else reposo[pr.frame_idx % reposo.size()]
	var marco := Vector4((f % 10) * 0.1, (f / 10) * 0.1, 0.1, 0.1)
	for s in [j._nucleo, j._capa1, j._capa2]:
		s.frame = f
		s.flip_h = j._lado_suave < 0.0
		(s.material as ShaderMaterial).set_shader_parameter("marco", marco)
	if j._sprite:
		j._sprite.flip_h = j._lado_suave < 0.0   # el dibujo mira a la derecha
