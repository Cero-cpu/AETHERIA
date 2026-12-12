extends Node2D
## Banco de pruebas de las piezas 3.5: pickup, interactuable, oleada con goblin, civil, efectos.

func _ready() -> void:
	var jugador := CharacterBody2D.new()
	jugador.add_to_group("player")
	var cs := CollisionShape2D.new()
	cs.shape = CircleShape2D.new()
	jugador.add_child(cs)
	add_child(jugador)
	jugador.global_position = Vector2(100, 0)

	var pk: IngredientePickup = load("res://sistemas/recoleccion/ingrediente_pickup.tscn").instantiate()
	pk.id = "musgo_lunar"
	pk.position = Vector2(120, 0)
	add_child(pk)

	var it := Interactuable.new()
	it.id = "prueba"
	var cs2 := CollisionShape2D.new()
	cs2.shape = RectangleShape2D.new()
	it.add_child(cs2)
	it.position = Vector2(100, 0)
	it.interactuado.connect(func(i): print("interactuado ", i))
	add_child(it)

	var ol := OleadaEnemigos.new()
	ol.escenas = [load("res://personajes_scenes/POR REINOS/Sylvaneth/enemigos/goblin/goblin.tscn")]
	var m := Marker2D.new()
	m.position = Vector2(400, 0)
	ol.add_child(m)
	add_child(ol)
	ol.oleada_completada.connect(func(): print("oleada completada"))
	ol.iniciar()
	await get_tree().create_timer(1.0).timeout
	print("enemigos: ", ol.enemigos.size())
	var drop := DropIngredientes.new()
	ol.enemigos[0].add_child(drop)
	ol.enemigos[0].recibir_dano(9999.0, Vector2.ZERO)
	it.interactuar()

	for t in ["aldeana", "aldeano_sombrero", "anciano", "comerciante"]:
		var c: Civil = load("res://capitulos/cap1/npcs/civil.tscn").instantiate()
		c.tipo = t
		c.position = Vector2(-200 + 60 * ["aldeana", "aldeano_sombrero", "anciano", "comerciante"].find(t), 100)
		add_child(c)
		c.huir(c.position.x + 100)
	var cam := Camera2D.new()
	add_child(cam)
	EfectosCine.sacudir(cam, 6.0, 0.3)
	await get_tree().create_timer(2.5).timeout
	print("prueba ok; pickups: ", get_tree().get_nodes_in_group("player").size())
