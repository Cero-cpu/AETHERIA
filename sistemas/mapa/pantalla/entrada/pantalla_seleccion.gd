class_name PantallaSeleccion
extends PantallaModulo
## Selección de un punto de guardado activo en el mapa y viaje rápido hasta él.


func seleccionar(id: String) -> void:
	p.sel = id
	p.btn_viajar.visible = id != ""
	p.lbl_sel.text = ""
	if id != "":
		for cp in DatosMapa.cargar().get("checkpoints", []):
			if cp.id == id:
				p.lbl_sel.text = "Punto de guardado · " + Mundo.nombre_sala(cp.sala)
	p.lienzo.queue_redraw()


## Toque/clic en pantalla: selecciona el cristal activo más cercano (a menos de 44 px).
func tocar(pos: Vector2) -> void:
	var mejor := ""
	var d_min := 44.0
	for cp in DatosMapa.cargar().get("checkpoints", []):
		if not Mundo.checkpoints_activados.has(cp.id):
			continue
		var c := p.xf * DatosMapa.a_mapa(cp.sala, Vector2(cp.pos[0], cp.pos[1]))
		if c.distance_to(pos) < d_min:
			d_min = c.distance_to(pos)
			mejor = cp.id
	seleccionar(mejor)


func viajar() -> void:
	if p.sel == "":
		return
	var sala := ""
	for cp in DatosMapa.cargar().get("checkpoints", []):
		if cp.id == p.sel:
			sala = cp.sala
	var ruta := Mundo.ruta_de(sala)
	if ruta == "":
		return
	var destino := p.sel
	p.cerrar()
	Audio.sfx("puerta_abrir")
	SceneManager.change_scene(ruta, destino, false, "iris")
