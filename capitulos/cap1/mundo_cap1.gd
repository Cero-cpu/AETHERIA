extends RefCounted
## Datos geográficos del Capítulo 1. Las posiciones se ajustan solo aquí.
## puertas: "existente" = ya hay un nodo en la escena (no se crea); si no, pos/tam/hacia/spawn_destino.

const SALAS := {
	"c1_e1_cabana": {
		"ruta": "res://capitulos/cap1/escenas/c1_e1_cabana.tscn", "nombre": "Cabaña de Vespera",
		"puertas": {"der": {"existente": "Salida/PuertaSalida", "hacia": "c1_e2_sendero", "spawn_destino": "inicio"}},
		"spawns": {"desde_e2": Vector2(370, -2)},
		"checkpoints": {"cp_cabana": {"pos": Vector2(200, -2), "modo": "interactuable", "habilitado": false}},
	},
	"c1_e2_sendero": {
		"ruta": "res://capitulos/cap1/escenas/c1_e2_sendero.tscn", "nombre": "Sendero de Umbravia",
		"puertas": {
			"izq": {"pos": Vector2(14, -60), "tam": Vector2(24, 160), "hacia": "c1_e1_cabana", "spawn_destino": "desde_e2"},
			"der": {"existente": "%Salida", "hacia": "c1_e3_bosque_marchito", "spawn_destino": "inicio"},
		},
		"spawns": {"desde_e3": Vector2(2400, -2)},
		"checkpoints": {"cp_e2_entrada": {"pos": Vector2(110, -2), "modo": "auto"}},
	},
	"c1_e3_bosque_marchito": {
		"ruta": "res://capitulos/cap1/escenas/c1_e3_bosque_marchito.tscn", "nombre": "Bosque marchito",
		"puertas": {
			"izq": {"pos": Vector2(14, -60), "tam": Vector2(24, 160), "hacia": "c1_e2_sendero", "spawn_destino": "desde_e3"},
			"der": {"existente": "%Salida", "hacia": "c1_e4_lumenar", "spawn_destino": "inicio"},
		},
		"spawns": {"desde_e4": Vector2(2380, -2)},
		"checkpoints": {"cp_e3_entrada": {"pos": Vector2(110, -2), "modo": "auto"}},
	},
	"c1_e4_lumenar": {
		"ruta": "res://capitulos/cap1/escenas/c1_e4_lumenar.tscn", "nombre": "Lumenar",
		"puertas": {
			"izq": {"pos": Vector2(-620, -60), "tam": Vector2(24, 160), "hacia": "c1_e3_bosque_marchito", "spawn_destino": "desde_e4"},
			"der": {"pos": Vector2(1745, -60), "tam": Vector2(24, 160), "hacia": "c1_e5_plaza", "spawn_destino": "inicio"},
		},
		"spawns": {"desde_e5": Vector2(1680, -50)},
		"checkpoints": {"cp_e4_colina": {"pos": Vector2(-380, -50), "modo": "auto"}},
	},
	"c1_e5_plaza": {
		"ruta": "res://capitulos/cap1/escenas/c1_e5_plaza.tscn", "nombre": "Plaza de Lumenar",
		"puertas": {"izq": {"pos": Vector2(-60, -60), "tam": Vector2(24, 160), "hacia": "c1_e4_lumenar", "spawn_destino": "desde_e5"}},
		"checkpoints": {
			"cp_e5_entrada": {"pos": Vector2(380, -2), "modo": "auto"},
			"cp_e5_fuente": {"pos": Vector2(900, -2), "modo": "interactuable", "habilitado": false},
		},
	},
}
const SALA_INICIAL := "c1_e1_cabana"
