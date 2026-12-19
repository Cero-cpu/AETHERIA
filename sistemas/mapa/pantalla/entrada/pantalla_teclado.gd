class_name PantallaTeclado
extends PantallaModulo
## Teclado y mando con el mapa abierto: mover (flechas/WASD), zoom (+ − / LB RB) y centrar (C).


func actualizar(delta: float) -> void:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		dir.y += 1.0
	if dir != Vector2.ZERO:
		p.cam.mover_pantalla(-dir.limit_length(1.0) * PantallaConfig.VEL_PAN * delta)
	var zf := 0.0
	if _tecla(KEY_EQUAL, KEY_KP_ADD, JOY_BUTTON_RIGHT_SHOULDER):
		zf += 1.0
	if _tecla(KEY_MINUS, KEY_KP_SUBTRACT, JOY_BUTTON_LEFT_SHOULDER):
		zf -= 1.0
	if zf != 0.0:
		p.cam.zoom_por(pow(2.0, zf * delta * 1.5))
	if Input.is_physical_key_pressed(KEY_C):
		p.cam.centrar_en_jugador()


func _tecla(a: Key, b: Key, boton: JoyButton) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) or Input.is_joy_button_pressed(0, boton)
