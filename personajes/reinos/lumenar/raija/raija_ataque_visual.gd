class_name RaijaAtaqueVisual
extends RefCounted
## Shader de luz radiante del ataque de Raija: lo activa, avanza y lo apaga.

const SHADER = preload("res://personajes/reinos/lumenar/raija/ataque_raija.gdshader")

var material := ShaderMaterial.new()


func _init() -> void:
	material.shader = SHADER


func asegurar(personaje: PersonajeBase) -> void:
	if personaje and personaje.animated_sprite and personaje.animated_sprite.material != material:
		personaje.animated_sprite.material = material


func iniciar(direccion: float) -> void:
	material.set_shader_parameter("activo", 1.0)
	material.set_shader_parameter("progreso", 0.0)
	material.set_shader_parameter("direccion", direccion)
	material.set_shader_parameter("flash_hit", 1.0)


func avanzar(progreso: float, delta: float) -> void:
	material.set_shader_parameter("progreso", progreso)
	_bajar("flash_hit", 10.0, delta)


func desvanecer(delta: float) -> void:
	_bajar("activo", 6.0, delta)
	_bajar("flash_hit", 10.0, delta)


func apagar() -> void:
	material.set_shader_parameter("activo", 0.0)
	material.set_shader_parameter("flash_hit", 0.0)


func _bajar(nombre: String, velocidad: float, delta: float) -> void:
	var valor := float(material.get_shader_parameter(nombre))
	if valor > 0.0:
		material.set_shader_parameter(nombre, move_toward(valor, 0.0, delta * velocidad))
