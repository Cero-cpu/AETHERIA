class_name DatosMapa
extends RefCounted
## Lectura (con caché) de capitulos/cap1/mapa_cap1.json. Solo lectura.

const RUTA := "res://capitulos/cap1/mapa_cap1.json"
const RUTA_MARCAS := "res://capitulos/cap1/marcas_mapa.json"
static var _cache: Dictionary = {}
static var _marcas_cache: Dictionary = {}

static func cargar() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var f := FileAccess.open(RUTA, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		_cache = d
	return _cache

static func salas() -> Dictionary:
	return cargar().get("salas", {})

static func offset_de(sala: String) -> Vector2:
	var o: Array = salas().get(sala, {}).get("offset", [0, 0])
	return Vector2(o[0], o[1])

static func rect_de(sala: String) -> Rect2:
	var r: Array = salas().get(sala, {}).get("rect", [0, 0, 0, 0])
	return Rect2(r[0], r[1], r[2], r[3])

## Rect de la sala ya en coordenadas de mapa (rect + offset).
static func rect_mapa(sala: String) -> Rect2:
	var r := rect_de(sala)
	r.position += offset_de(sala)
	return r

static func a_mapa(sala: String, pos_local: Vector2) -> Vector2:
	return offset_de(sala) + pos_local

## Zonas y marcas (tienda, jefe) del capítulo: capitulos/cap1/marcas_mapa.json.
static func _marcas_datos() -> Dictionary:
	if not _marcas_cache.is_empty():
		return _marcas_cache
	var f := FileAccess.open(RUTA_MARCAS, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		_marcas_cache = d
	return _marcas_cache

static func zonas() -> Array:
	return _marcas_datos().get("zonas", [])

static func marcas() -> Array:
	return _marcas_datos().get("marcas", [])

## Zona a la que pertenece una sala ({} si ninguna).
static func zona_de(sala: String) -> Dictionary:
	for z in zonas():
		if sala in z.get("salas", []):
			return z
	return {}
