extends SceneTree
## Genera res://capitulos/cap1/mapa_cap1.json midiendo el rect de cada sala (unión de los TileMapLayer del grupo "tilemap")
## y encadenando las conexiones (BFS desde SALA_INICIAL).
##   godot --headless --path /home/cachy/aetheria -s res://capitulos/cap1/escenas/herramientas/generar_mapa.gd
##   (añadir `-- --comprobar` para solo verificar: sale con 1 si el JSON no coincide)
## Los autoloads no existen en _init(): el trabajo va en el primer process_frame.

const DATOS := preload("res://capitulos/cap1/mundo_cap1.gd")
const SALTO_MIN := 256.0     # altura mínima del rect (e4 no tiene LimitesCamara)
const HUECO := 32.0          # separación entre salas contiguas en el mapa
const SALIDA := "res://capitulos/cap1/mapa_cap1.json"

func _init() -> void:
	process_frame.connect(_generar, CONNECT_ONE_SHOT)

func _generar() -> void:
	var salas: Dictionary = DATOS.SALAS
	var rects := {}
	var puertas := []     # {sala,id,pos,hacia}
	var cps := []
	for sid in salas:
		var d: Dictionary = salas[sid]
		var raiz: Node = (load(d.ruta) as PackedScene).instantiate()
		var r := RectSala.calcular(raiz)
		if r.size.y < SALTO_MIN:
			var extra := SALTO_MIN - r.size.y
			r = Rect2(r.position.x, r.position.y - extra, r.size.x, SALTO_MIN)   # crece hacia arriba (el suelo queda abajo)
		rects[sid] = r
		for pid in d.get("puertas", {}):
			var p: Dictionary = d.puertas[pid]
			var pos := Vector2.ZERO
			if p.has("existente"):
				var nodo := raiz.get_node_or_null(NodePath(p.existente))
				if nodo is Node2D:
					pos = RectSala._a_raiz(nodo, raiz) * Vector2.ZERO
				else:
					push_warning("generar_mapa: no existe " + str(p.existente) + " en " + sid)
			else:
				pos = p.pos
			puertas.append({"sala": sid, "id": pid, "pos": pos, "hacia": p.hacia})
		for cid in d.get("checkpoints", {}):
			cps.append({"sala": sid, "id": cid, "pos": _pos_checkpoint(raiz, cid, d.checkpoints[cid].pos)})
		raiz.free()
	# Disposición BFS
	var offsets := {DATOS.SALA_INICIAL: Vector2.ZERO}
	var cola := [DATOS.SALA_INICIAL]
	while not cola.is_empty():
		var a: String = cola.pop_front()
		for p in puertas:
			if p.sala != a or offsets.has(p.hacia) or not rects.has(p.hacia):
				continue
			var b: String = p.hacia
			var ra: Rect2 = rects[a]
			var derecha: bool = p.pos.x > ra.get_center().x
			var vuelta = null
			for q in puertas:
				if q.sala == b and q.hacia == a:
					vuelta = q
			var oy: float = offsets[a].y + (p.pos.y - vuelta.pos.y if vuelta != null else 0.0)
			var rb: Rect2 = rects[b]
			var ox: float
			if derecha:
				ox = offsets[a].x + ra.end.x - rb.position.x + HUECO
			else:
				ox = offsets[a].x + ra.position.x - rb.end.x - HUECO
			var ov = salas[b].get("offset_mapa", null)
			offsets[b] = ov if ov is Vector2 else Vector2(ox, oy)
			cola.append(b)
	var js := {"version": 1, "salas": {}, "puertas": [], "checkpoints": []}
	for sid in salas:
		var r: Rect2 = rects[sid]
		var o: Vector2 = offsets.get(sid, Vector2.ZERO)
		js.salas[sid] = {"rect": [_i(r.position.x), _i(r.position.y), _i(r.size.x), _i(r.size.y)],
			"offset": [_i(o.x), _i(o.y)], "nombre": salas[sid].get("nombre", sid)}
	for p in puertas:
		js.puertas.append({"sala": p.sala, "id": p.id, "pos": [_i(p.pos.x), _i(p.pos.y)], "hacia": p.hacia})
	for c in cps:
		js.checkpoints.append({"sala": c.sala, "id": c.id, "pos": [_i(c.pos.x), _i(c.pos.y)]})
	var texto := JSON.stringify(js, "\t", false) + "\n"
	if OS.get_cmdline_user_args().has("--comprobar"):
		var f := FileAccess.open(SALIDA, FileAccess.READ)
		var actual := f.get_as_text() if f else ""
		var ok := actual == texto
		print("OK: mapa_cap1.json coincide" if ok else "FALLO: mapa_cap1.json no coincide")
		quit(0 if ok else 1)
		return
	var w := FileAccess.open(SALIDA, FileAccess.WRITE)
	w.store_string(texto)
	w.close()
	print("generar_mapa: escrito ", SALIDA, " (", salas.size(), " salas)")
	quit(0)

func _i(v: float) -> int:
	return int(roundf(v))

## Posición del PuntoGuardado colocado en la escena (manda sobre mundo_cap1.gd), relativa a la raíz.
func _pos_checkpoint(raiz: Node, cid: String, por_defecto: Vector2) -> Vector2:
	for n in raiz.find_children("*", "Area2D", true, false):
		if n.has_method("get_door_id") and n.get_door_id() == cid:
			var pos := (n as Node2D).position
			var p := n.get_parent()
			while p != raiz and p is Node2D:
				pos = (p as Node2D).transform * pos
				p = p.get_parent()
			return pos
	return por_defecto
