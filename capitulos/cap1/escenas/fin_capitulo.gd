extends Control
## Pantalla de cierre del Capítulo 1: rótulos en fundido, guarda el progreso y vuelve a la entrada.

const SIGUIENTE := "res://UI_interfaces/scenas_inicio_juego/entrar_al_juego/entrada.tscn"
const RUTA_PROGRESO := "user://progreso.cfg"
const DORADO := Color(0.96, 0.8, 0.38)

@onready var _rotulos: Array[Label] = [$Rotulos/Titulo, $Rotulos/Capitulo, $Rotulos/Frase, $Rotulos/Fin]
@onready var _boton: Button = $Continuar

func _ready() -> void:
	EstadoJuego.flags["cap1_completado"] = true
	_guardar_progreso()
	Partida.al_completar_capitulo(1)
	Hud.desactivar()
	Audio.musica("victoria", 0.5)
	Audio.ambiente("")
	get_tree().create_timer(12.0).timeout.connect(func():
		if Audio.musica_actual() == "victoria":
			Audio.musica("menu", 2.0))
	for r in _rotulos:
		r.modulate.a = 0.0
	_boton.modulate.a = 0.0
	_boton.disabled = true
	_boton.pressed.connect(_on_continuar)
	_secuencia()

func _guardar_progreso() -> void:
	var cfg := ConfigFile.new()
	cfg.load(RUTA_PROGRESO)
	cfg.set_value("progreso", "cap1_completado", true)
	cfg.save(RUTA_PROGRESO)

func _secuencia() -> void:
	await get_tree().create_timer(1.0).timeout
	for i in _rotulos.size():
		var ultimo := i == _rotulos.size() - 1
		var t := create_tween()
		t.tween_property(_rotulos[i], "modulate:a", 1.0, 1.4)
		t.tween_interval(2.2 if not ultimo else 0.8)
		if not ultimo:
			t.tween_property(_rotulos[i], "modulate:a", 0.0, 1.2)
		await t.finished
		if not is_inside_tree(): return
	var tb := create_tween()
	tb.tween_property(_boton, "modulate:a", 1.0, 0.8)
	await tb.finished
	_boton.disabled = false
	_boton.grab_focus()

func _on_continuar() -> void:
	_boton.disabled = true
	SceneManager.change_scene(SIGUIENTE, "")
