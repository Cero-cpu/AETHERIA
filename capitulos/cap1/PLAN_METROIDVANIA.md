# Plan: AETHERIA → metroidvania (guardado, mapa, backtracking)

Base: Godot 4.7.2, Capítulo 1 lineal ya testeado (ver PLAN_CAP1.md, sección «APIs reales»).
Objetivo: (A) guardado y checkpoints, (B) mapa y minimapa, (C) volver a salas anteriores sin romper el guion.

## 0. Reglas para quien implemente
- **Antes de empezar:** el árbol de trabajo tiene ~40 archivos modificados sin commit (incluidos los .tscn de e1/e2/e3 y entrada.gd). Pide al usuario que haga commit o una etiqueta. No reviertas nada.
- **No se edita ningún .tscn existente.** Puertas de vuelta, spawns y checkpoints se crean **en tiempo de ejecución a partir de datos** (`capitulos/cap1/mundo_cap1.gd`). Si el usuario coloca después a mano un nodo con el mismo id, ese nodo manda y el de datos no se crea.
- **La primera pasada del Cap. 1 tiene que comportarse igual que hoy.** Todo lo nuevo de los directores va en ramas `if completa()` / `if hecho(...)`. El código de la primera vez no se reordena.
- Código, nombres y comentarios en español. Comprobar `is_inside_tree()` después de cada `await`.
- Comprobación base después de cada tarea: `godot --headless --path /home/cachy/aetheria --quit 2>&1 | grep -iE "error|parse"` → sin salida.

## 1. Decisiones de arquitectura

| # | Decisión | Por qué |
|---|---|---|
| D1 | **Hechos de sala = claves en `EstadoJuego.flags` con prefijo de sala**: `"<sala_id>/<clave>"` (p. ej. `c1_e5_plaza/jefe`). Sin autoload nuevo para esto. | `flags` ya entra en la instantánea (reintento) y es fácil de serializar. Una sola fuente de verdad, y el rollback al morir sigue funcionando gratis. |
| D2 | `sala_id` = nombre del .tscn sin extensión (`c1_e2_sendero`). | Se deduce solo, es estable y no hay que tocar escenas. |
| D3 | Cada sala tiene dos modos. **Guion** (`not completa()`): el código actual tal cual. **Libre** (`completa()`): sin secuencias, salidas abiertas, interactuables de guion apagados. Un hecho solo se escribe **al terminar** una etapa; nunca se guarda progreso a medias de una secuencia. | Si se corta la app, se muere o se vuelve atrás, una secuencia sin terminar simplemente vuelve a empezar desde el principio de la sala. Es el mismo comportamiento ya probado de `reintentar_escena`. |
| D4 | **Puertas de vuelta bloqueadas mientras la sala no esté completa** (`bloquear_atras_hasta_completar = true` por defecto). | Así la primera pasada sigue siendo lineal e idéntica a la testeada. El metroidvania se abre sala a sala. |
| D5 | Autoload nuevo **`Mundo`** (geografía en ejecución: registro de salas, sala actual, visitadas, crear puertas/spawns/checkpoints desde datos). No escribe en disco. | Separa lo espacial de la persistencia. Lo usan el mapa y los directores. |
| D6 | Autoload nuevo **`Partida`** (persistencia y ciclo de vida: nueva/continuar, JSON versionado, checkpoints, reaparecer, pausa en Android). | Un único sitio que escribe `user://partida.json`. Audio sigue aparte en `user://audio.cfg`. |
| D7 | **Habilidades acumulativas**: `EstadoJuego.habilidades_desbloqueadas` (se guarda) ∪ `habilidades_iniciales` de la sala. `["__ninguna"]` sigue siendo una restricción de sala (cabaña, Lumenar). `set_habilidades()` pasa a ser la lista *efectiva* (no se guarda). | Al volver de e3 a e2 no pierdes el Sello. En la primera pasada el resultado es idéntico (la unión coincide con la lista de cada sala). El jefe sigue usando `set_habilidades` para la definitiva sin hacerla permanente. |
| D8 | **Muerte**: si el checkpoint está en la sala actual y la sala está en modo libre → *reaparición suave* (sin recargar: revivir + teletransporte). En cualquier otro caso → `restaurar_instantanea()` + recargar la sala del checkpoint en su spawn. | La recarga es el camino robusto con secuencias en curso (jefe, oleadas) y equivale a lo de hoy. La reaparición suave cubre caídas en modo libre. |
| D9 | Hay **posición** (dónde sigue «Continuar»: sala + spawn de entrada o checkpoint) y **checkpoint** (dónde reapareces al morir). Nunca se guardan coordenadas sueltas, solo ids de spawn. | Evita aparecer en mitad del aire o de una cinemática. |
| D10 | El **rect de cada sala para el mapa** es la unión de los `TileMapLayer` del grupo `tilemap` (el mismo criterio que `camara_base.gd:27`). Una herramienta headless lo calcula y monta el mapa encadenando conexiones; resultado en `capitulos/cap1/mapa_cap1.json`. | No hay que dibujar las salas a mano. En móvil no se instancian las salas para pintar el mapa. |
| D11 | Mapa y minimapa son consumidores de solo lectura (`Mundo` + JSON) y se cuelgan del `Hud`. | El trabajo queda aislado en `sistemas/mapa/` más una edición pequeña de hud.gd. |

Rects medidos (headless, unión de los TileMapLayer en grupo `tilemap`, en px de mundo):
e1 `(-48,-192, 528×304)` · e2 `(0,-256, 2560×400)` · e3 `(0,-256, 2560×400)` · e4 `(-640,-64, 2416×96)` · e5 `(-80,-80, 2016×256)`.
e4 no tiene `LimitesCamara`, así que el mapa aplica una altura mínima de 256.

## 2. Contratos de API

### 2.1 EstadoJuego (sistemas/estado_juego/estado_juego.gd), solo añadidos
```gdscript
signal hecho_marcado(sala: String, clave: String)
var habilidades_desbloqueadas: Array[String] = []

func hecho(sala: String, clave: String) -> bool          # flags.get(sala + "/" + clave, false)
func marcar_hecho(sala: String, clave: String, valor := true) -> void   # escribe y emite
func desbloquear_habilidades(lista: Array[String]) -> void   # ignora ids que empiezan por "__"
func a_diccionario() -> Dictionary    # {"flags", "ingredientes", "habilidades_desbloqueadas"}
func desde_diccionario(d: Dictionary) -> void   # tolerante a claves ausentes; ingredientes con int(); emite ingredientes_cambiados
```
- `reiniciar()`: además vacía `habilidades_desbloqueadas` (sigue conservando `cap1_completado`).
- `guardar_instantanea()` / `restaurar_instantanea()`: añadir `habilidades_desbloqueadas`.
- `reintentar_escena()`: se mantiene (es el fallback de `Partida`), pero usa `SceneManager.current_spawn_door_id` en lugar de `"inicio"` fijo, con `"inicio"` si está vacío.

Claves de hechos reservadas: `completa`, `pickup/<ruta_nodo>`, `enemigo/<ruta_nodo>`, `atajo/<id>`. Propias de e5: `despojados`, `jefe`, `epilogo`.
Flags globales: `cap1_completado`, `marca_muneca`, `c1_jefe_derrotado` (nuevo) y `e5_despojados_hechos` (legado: se sigue leyendo y escribiendo).

### 2.2 SceneManager (sistemas/scene_transition/scene_manager.gd), solo añadidos
```gdscript
signal escena_lista(ruta: String, spawn_id: String)   # tras colocar al jugador, antes del fade-in
var cambiando := false        # true desde el fade-out hasta colocar al jugador
var destino := {"ruta": "", "spawn": ""}   # el cambio en curso (lo usa Partida si la app se pausa en mitad)
func fundido(alfa: float, dur := 0.4) -> void   # await-able, usa FadeRect
```
- `change_scene`: `if cambiando: return` al principio; `cambiando = false` en la rama de error (y fade de vuelta) y al terminar.
- `_position_player_at_spawn`: si no encuentra el id y este no es `"inicio"`, reintenta con `"inicio"` (`push_warning`).

### 2.3 Mundo (NUEVO autoload `sistemas/mundo/mundo.gd`, extends Node)
```gdscript
signal sala_entrada(sala_id: String)
signal descubrimiento_cambiado
const CAPITULOS := ["res://capitulos/cap1/mundo_cap1.gd"]   # cada uno con const SALAS: Dictionary
var sala_actual := ""          # "" fuera de salas (menú, c1_fin); validar con _raiz == current_scene
var spawn_entrada := "inicio"
var visitadas: Dictionary = {}               # sala_id -> true
var checkpoints_activados: Dictionary = {}   # cp_id -> sala_id

func id_de_escena(raiz: Node) -> String       # raiz.scene_file_path.get_file().get_basename()
func id_de_ruta(ruta: String) -> String       # ruta.get_file().get_basename()
func existe(sala_id: String) -> bool
func ruta_de(sala_id: String) -> String
func datos_sala(sala_id: String) -> Dictionary
func nombre_sala(sala_id: String) -> String
func preparar_sala(raiz: Node, director: Node) -> void   # ver 2.3.1
func puertas() -> Array          # PuertaSala creadas en la sala actual
func punto(cp_id: String) -> Node    # PuntoGuardado o null
func habilitar_punto(cp_id: String, si: bool) -> void   # tolerante a null
func reiniciar() -> void
func a_diccionario() -> Dictionary  /  func desde_diccionario(d: Dictionary) -> void
```

#### 2.3.1 preparar_sala (delicado: el padre está «ocupado» durante el _ready del director)
```gdscript
func preparar_sala(raiz: Node, _director: Node) -> void:
	_raiz = raiz
	sala_actual = id_de_escena(raiz)
	spawn_entrada = SceneManager.current_spawn_door_id if SceneManager.current_spawn_door_id != "" else "inicio"
	_puertas.clear(); _puntos.clear()
	var d := datos_sala(sala_actual)
	if d.is_empty():
		push_warning("Mundo: sala sin datos " + sala_actual); return
	var cont := Node2D.new(); cont.name = "MundoRuntime"
	for sid in d.get("spawns", {}):
		if _hay_nodo_con_id(raiz, "spawn_points", sid): continue
		var m := Marker2D.new(); m.set_script(SPAWN_SCRIPT); m.set("door_id", sid)
		m.position = d.spawns[sid]; cont.add_child(m)
	for pid in d.get("puertas", {}):
		var p: Dictionary = d.puertas[pid]
		if p.has("existente") or _hay_nodo_con_id(raiz, "puertas_sala", pid): continue
		var pu := PuertaSala.crear(pid, p); cont.add_child(pu); _puertas.append(pu)
	if ResourceLoader.exists(PUNTO_ESCENA):     # lo aporta la tarea A; sin ella no hay checkpoints
		for cid in d.get("checkpoints", {}):
			if _hay_nodo_con_id(raiz, "puntos_guardado", cid): continue
			var c: Dictionary = d.checkpoints[cid]
			var cp := (load(PUNTO_ESCENA) as PackedScene).instantiate()
			cp.id = cid; cp.automatico = c.get("modo", "auto") == "auto"
			cp.habilitado = c.get("habilitado", true); cp.position = c.pos
			cont.add_child(cp); _puntos[cid] = cp
	raiz.add_child.call_deferred(cont)   # NO add_child directo: el padre está ocupado montando hijos
	if not visitadas.has(sala_actual):
		visitadas[sala_actual] = true; descubrimiento_cambiado.emit()
	sala_entrada.emit(sala_actual)
```
El `call_deferred` se ejecuta al final del frame 0. `SceneManager` coloca al jugador 2 frames después, así que los spawns de datos ya existen para entonces.

### 2.4 Datos del capítulo: `capitulos/cap1/mundo_cap1.gd` (NUEVO, extends RefCounted, solo `const SALAS`)
```gdscript
const SALAS := {
 "c1_e1_cabana": {"ruta": "res://capitulos/cap1/escenas/c1_e1_cabana.tscn", "nombre": "Cabaña de Vespera",
   "puertas": {"der": {"existente": "Salida/PuertaSalida", "hacia": "c1_e2_sendero", "spawn_destino": "inicio"}},
   "spawns": {"desde_e2": Vector2(370, -2)},          # = RetrocesoPuerta; NO solapar PuertaSalida (452)
   "checkpoints": {"cp_cabana": {"pos": Vector2(200, -2), "modo": "interactuable", "habilitado": false}}},
 "c1_e2_sendero": {"ruta": ".../c1_e2_sendero.tscn", "nombre": "Sendero de Umbravia",
   "puertas": {"izq": {"pos": Vector2(14, -60), "tam": Vector2(24, 160), "hacia": "c1_e1_cabana", "spawn_destino": "desde_e2"},
               "der": {"existente": "%Salida", "hacia": "c1_e3_bosque_marchito", "spawn_destino": "inicio"}},
   "spawns": {"desde_e3": Vector2(2400, -2)},
   "checkpoints": {"cp_e2_entrada": {"pos": Vector2(110, -2), "modo": "auto"}}},
 "c1_e3_bosque_marchito": {... "nombre": "Bosque marchito",
   "puertas": {"izq": {"pos": Vector2(14, -60), "tam": Vector2(24, 160), "hacia": "c1_e2_sendero", "spawn_destino": "desde_e3"},
               "der": {"existente": "%Salida", "hacia": "c1_e4_lumenar", "spawn_destino": "inicio"}},
   "spawns": {"desde_e4": Vector2(2400, -2)},
   "checkpoints": {"cp_e3_entrada": {"pos": Vector2(110, -2), "modo": "auto"}}},
 "c1_e4_lumenar": {... "nombre": "Lumenar",
   "puertas": {"izq": {"pos": Vector2(-620, -60), "tam": Vector2(24, 160), "hacia": "c1_e3_bosque_marchito", "spawn_destino": "desde_e4"},
               "der": {"pos": Vector2(1745, -60), "tam": Vector2(24, 160), "hacia": "c1_e5_plaza", "spawn_destino": "inicio"}},
   "spawns": {"desde_e5": Vector2(1680, -50)},
   "checkpoints": {"cp_e4_colina": {"pos": Vector2(-380, -50), "modo": "auto"}}},
 "c1_e5_plaza": {... "nombre": "Plaza de Lumenar",
   "puertas": {"izq": {"pos": Vector2(-60, -60), "tam": Vector2(24, 160), "hacia": "c1_e4_lumenar", "spawn_destino": "desde_e5"}},
   "checkpoints": {"cp_e5_entrada": {"pos": Vector2(380, -2), "modo": "auto"},     # = spawn "inicio": se activa al aparecer
                   "cp_e5_fuente": {"pos": Vector2(900, -2), "modo": "interactuable", "habilitado": false}}},
}
const SALA_INICIAL := "c1_e1_cabana"
```
Muros reales: e1 de −52 a 484 · e2/e3 de −8 a 2568 · e4 de −644 a 1772 · e5 sin muros (suelo de −80 a 1936).
Las posiciones son un primer encaje y se ajustan **solo en este archivo**. La `y` de e4 (suelo ≈ −48) hay que confirmarla con una captura.

### 2.5 PuertaSala (NUEVO `sistemas/mundo/puerta_sala.gd`, `class_name PuertaSala extends Area2D`)
```gdscript
@export var id := ""; @export var sala_destino := ""; @export var spawn_destino := "inicio"
@export var habilitada := true          # la pone DirectorEscena.bloquear_conexiones()
@export var requiere_flag := ""         # clave completa en EstadoJuego.flags ("" = sin requisito)
static func crear(pid: String, datos: Dictionary) -> PuertaSala   # CollisionShape2D Rectangle(tam), layer 0, mask todo
# _ready: add_to_group("puertas_sala"); visual mínimo (franja vertical con degradado violeta, alfa 0.35; gris si !habilitada)
# Armado: _armada = false hasta que pasen 0.5 s Y el jugador no se solape (comprobar en _physics_process).
#   Evita el rebote de aparecer junto a la puerta y volver a salir.
# body_entered(jugador): ignorar si !_armada, _usada, !habilitada, falta el flag, jugador.entrada_bloqueada,
#   jugador.is_dead o SceneManager.cambiando. Si no: _usada = true; Audio.sfx("puerta_abrir");
#   SceneManager.change_scene(Mundo.ruta_de(sala_destino), spawn_destino)
```

### 2.6 DirectorEscena (sistemas/capitulos/director_escena.gd), añadidos
```gdscript
@export var bloquear_atras_hasta_completar := true
var sala_id := ""
var en_secuencia := false     # true mientras corre el guion de primera vez

func get_sala_id() -> String  # perezoso: vale antes de super._ready() (e1 y e5 lo necesitan)
func hecho(clave: String) -> bool              # EstadoJuego.hecho(get_sala_id(), clave)
func marcar(clave: String) -> void
func completa() -> bool                        # hecho("completa")
func completar() -> void                       # marcar("completa"); bloquear_conexiones(false); Partida.autoguardar("sala_completa")
func bloquear_conexiones(si: bool) -> void     # habilitada = !si en Mundo.puertas()
func es_libre() -> bool                        # completa() and !en_secuencia and jugador and !jugador.entrada_bloqueada and !DialogueManager.is_active
func _habilidades_efectivas() -> Array[String]
```
Cambios en `_ready` (orden importante):
```gdscript
func _ready() -> void:
	jugador = get_tree().get_first_node_in_group("player") as PersonajeBase
	Mundo.preparar_sala(get_parent(), self)                  # NUEVO, lo primero
	DialogueManager.event_triggered.connect(_on_evento)
	if jugador: ... (igual que ahora)
	EstadoJuego.desbloquear_habilidades(habilidades_iniciales)   # NUEVO
	EstadoJuego.set_habilidades(_habilidades_efectivas())        # antes: habilidades_iniciales
	EstadoJuego.guardar_instantanea()
	EstadoJuego.reintentando = false
	_aplicar_audio()
	bloquear_conexiones(bloquear_atras_hasta_completar and not completa())   # NUEVO
	en_secuencia = not completa()                                            # NUEVO
	await secuencia()
	en_secuencia = false                                                     # NUEVO

func _habilidades_efectivas() -> Array[String]:
	if habilidades_iniciales.has("__ninguna") or habilidades_iniciales.is_empty():
		return habilidades_iniciales.duplicate()      # restricción de sala / [] = todas (contrato previo)
	var r: Array[String] = habilidades_iniciales.duplicate()
	for h in EstadoJuego.habilidades_desbloqueadas:
		if not r.has(h): r.append(h)
	return r

func _on_muerte() -> void:
	await esperar(1.5)
	if is_inside_tree():
		Partida.reaparecer(self)       # antes: EstadoJuego.reintentar_escena()
```

### 2.7 Partida (NUEVO autoload `sistemas/partida/partida.gd`, extends Node, `process_mode = ALWAYS`)
```gdscript
signal guardado(ok: bool)
const VERSION := 1
var ruta_guardado := "user://partida.json"     # las pruebas lo cambian a user://pruebas/partida.json
var activa := false            # true tras nueva_partida()/continuar(); si es false, NUNCA escribe en disco
var posicion := {"sala": "", "spawn": ""}
var checkpoint := {"sala": "", "spawn": ""}
var tiempo_jugado := 0.0

func hay_partida() -> bool                 # existe un archivo legible y compatible (principal o .bak)
func resumen() -> Dictionary               # {existe, incompatible, sala_nombre, tiempo, cap1_completado, fecha}
func nueva_partida() -> void               # ver 2.7.2
func continuar() -> bool                   # cargar() + SceneManager.change_scene(ruta(posicion.sala), posicion.spawn)
func cargar() -> bool                      # lee, valida y migra; aplica en EstadoJuego/Mundo/Partida
func guardar(motivo := "", forzar := false) -> bool
func autoguardar(motivo: String) -> void   # throttle 2 s; no hace nada si !activa o SceneManager.cambiando
func activar_checkpoint(cp: Node) -> void  # checkpoint = {sala_actual, cp.get_door_id()}; guardar_instantanea; guardar
func reaparecer(director: Node) -> void    # ver 2.7.3
func al_completar_capitulo(n: int) -> void # posicion = checkpoint = {c1_e5_plaza, cp_e5_fuente}; guardar(forzar)
func borrar() -> void
```
En la versión stub de T0: `reaparecer()` = `EstadoJuego.reintentar_escena()`; `guardar()` devuelve false; el resto, valores vacíos.

#### 2.7.1 Formato `user://partida.json` (v1)
```json
{
  "version": 1,
  "juego": "aetheria",
  "guardado_en": "2026-12-12T18:03:11",
  "tiempo_jugado": 1834.2,
  "posicion":   {"sala": "c1_e3_bosque_marchito", "spawn": "inicio"},
  "checkpoint": {"sala": "c1_e3_bosque_marchito", "spawn": "cp_e3_entrada"},
  "estado": {
    "flags": {"marca_muneca": true, "c1_e1_cabana/completa": true, "c1_e2_sendero/pickup/Plantas/Planta1": true},
    "ingredientes": {"mandragora": 2, "musgo_lunar": 1},
    "habilidades_desbloqueadas": ["ataque_basico", "dash", "habilidad_1"]
  },
  "mundo": {"visitadas": ["c1_e1_cabana", "c1_e2_sendero"], "checkpoints_activados": {"cp_e2_entrada": "c1_e2_sendero"}}
}
```
Se guardan solo ids (nada de Vector2). Al leer: `int()` en contadores y `Array[String].assign()`.

**Escritura atómica:** escribir `ruta.tmp` → cerrar → copiar la principal a `ruta.bak` (si existe) → `DirAccess.rename(tmp, ruta)`. Comprobar `FileAccess.get_open_error()`.
**Lectura robusta:** principal → si falla el parseo, faltan claves o el tipo es incorrecto → `.bak` → si también falla, renombrar a `.corrupto` y devolver false.
- `version > VERSION` → `resumen().incompatible = true`; **nunca se sobrescribe sin confirmación** (Nueva partida pide confirmación).
- `_migrar(d)` encadena `v<n> → v<n+1>`; hoy no hay nada que migrar.
- Una `sala` desconocida cae a `{SALA_INICIAL, "inicio"}`.
- Compatibilidad: si no hay partida y `user://progreso.cfg` tiene `cap1_completado`, `nueva_partida()` copia ese flag.

#### 2.7.2 Ciclo de vida
- `nueva_partida()`: `EstadoJuego.reiniciar()` (se **saca** de director_e1) → `Mundo.reiniciar()` → `tiempo_jugado = 0` → `activa = true` → `checkpoint = posicion = {SALA_INICIAL, "inicio"}` → `SceneManager.change_scene(...)`.
- **Autoguardado al cambiar de sala:** `SceneManager.escena_lista` → si `Mundo.sala_actual != ""`, `posicion = {sala_actual, spawn_entrada}` y `guardar("sala")`.
- **Pausa en Android:**
```gdscript
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not activa: return
		if SceneManager.cambiando and SceneManager.destino.ruta != "":
			posicion = {"sala": Mundo.id_de_ruta(SceneManager.destino.ruta), "spawn": SceneManager.destino.spawn}
		elif Mundo.sala_actual != "":
			posicion = {"sala": Mundo.sala_actual, "spawn": Mundo.spawn_entrada}
		guardar("pausa", true)     # síncrono; el archivo pesa < 4 KB
```
- `tiempo_jugado` se acumula en `_process` si `activa`, `!get_tree().paused` y `Mundo.sala_actual != ""`.

#### 2.7.3 reaparecer (delicado)
```gdscript
func reaparecer(director: Node) -> void:
	if SceneManager.cambiando: return
	if DialogueManager.is_active: DialogueManager.skip_dialogue()
	var cp := checkpoint
	if not activa or cp.sala == "" or not Mundo.existe(cp.sala):
		EstadoJuego.reintentar_escena(); return          # comportamiento de hoy (F6, pruebas)
	if cp.sala == Mundo.sala_actual and director.es_libre():
		await _reaparicion_suave(director, Mundo.punto(cp.spawn)); return
	EstadoJuego.reintentando = true
	EstadoJuego.restaurar_instantanea()
	SceneManager.change_scene(Mundo.ruta_de(cp.sala), cp.spawn)

func _reaparicion_suave(director, punto) -> void:
	await SceneManager.fundido(1.0, 0.4)
	director.jugador.revivir(punto.global_position if punto else director.jugador.global_position)
	var cam := director.jugador.find_child("Camera2D", true, false) as Camera2D
	if cam: cam.reset_smoothing()
	await SceneManager.fundido(0.0, 0.4)
```

### 2.8 PuntoGuardado (NUEVO `sistemas/partida/punto_guardado.tscn/.gd`, `class_name PuntoGuardado extends Area2D`)
```gdscript
@export var id := ""
@export var automatico := true    # true: se activa al tocarlo. false: interactuable («Descansar»)
@export var habilitado := true : set = set_habilitado   # false = invisible y sin colisión
func get_door_id() -> String: return id          # también es spawn: add_to_group("spawn_points") y ("puntos_guardado")
signal activado(id: String)
```
- **Visual (por código, sin assets nuevos):** círculo de runas con `Line2D` (anillo de 12 px de radio en el suelo) + rombo `Polygon2D` flotando a 14 px + `CPUParticles2D` (≤ 16 partículas, `HALO_TEAL`). Inactivo: violeta apagado, alfa 0.5. Activo: dorado `#F5CC61` con pulso lento. Al activarse: pulso de escala ×1.6→1, `Audio.sfx("sello_astral", -6.0)`, `Hud.destello(Color(0.96,0.8,0.38), 0.25)` y una etiqueta flotante «Partida guardada» (copiar el patrón de `ingrediente_pickup.gd:77`).
- **Automático:** `body_entered` (jugador) → `Partida.activar_checkpoint(self)`. También funciona si el jugador aparece encima. No lo bloquea el modo cine: solo marca el punto de reaparición; los hechos que se guardan ya son coherentes.
- **Interactuable:** crear un hijo `Interactuable` (`sistemas/interaccion/interactuable.gd`, `dialogue_path` vacío). Con `interactuado`: si `DialogueManager.is_active` o `jugador.entrada_bloqueada` → ignorar. Si no: `jugador.curar(jugador.vida_maxima)` + `Partida.activar_checkpoint(self)` + efecto.

### 2.9 PersonajeBase (personaje_base.gd), añadido tras `curar()` (~l.585)
```gdscript
func revivir(pos: Vector2) -> void:
	is_dead = false; is_hit = false
	vida_actual = vida_maxima
	vida_cambiada.emit(vida_actual, vida_maxima)
	global_position = pos; velocity = Vector2.ZERO
	if animated_sprite:
		animated_sprite.play()                  # morir() puede haberlo pausado (l.624)
	play_anim_if_exists("idle")
	_iniciar_invulnerabilidad_tras_golpe()
```

### 2.10 Mapa (NUEVO `sistemas/mapa/`)
- `rect_sala.gd` (estático): `static func calcular(raiz: Node) -> Rect2` = unión de `layer.transform * Rect2(used_rect * tile_size)` para los TileMapLayer en grupo `tilemap`. Ya validado con los valores de la sección 1.
- `datos_mapa.gd` (estático, con caché): `static func cargar() -> Dictionary` (lee `capitulos/cap1/mapa_cap1.json`); `static func a_mapa(sala, pos_local: Vector2) -> Vector2` (= offset de la sala + pos_local).
- `dibujo_mapa.gd` (estático): `static func dibujar(ci: CanvasItem, xf: Transform2D, opciones: Dictionary)`. Pinta las salas visitadas (relleno índigo, borde violeta; la actual con borde dorado), las vecinas no visitadas solo con contorno punteado y «?», las puertas como huecos teal, los checkpoints como rombo (dorado si está activado, gris si no) y al jugador como punto blanco con pulso.
- `minimapa.gd` (Control, `clip_contents`, 180×110, arriba a la derecha dentro de `_contenido`): centrado en el jugador, escala 0.04, `queue_redraw` a 10 Hz con Timer. Al tocarlo se abre la pantalla de mapa.
- `pantalla_mapa.gd` (Control a pantalla completa, `process_mode = ALWAYS`): ajusta todas las salas visitadas a la pantalla, muestra el nombre de la sala y una leyenda, y un botón «Cerrar» de 64 px dentro de `ZonaSegura`. `abrir()`/`cerrar()` con `get_tree().paused` y `Hud.pausar_botones_tactiles(true/false)`.
  - **No se abre** si `!Hud.visible`, `DialogueManager.is_active`, `jugador.entrada_bloqueada`, `jugador.is_dead` o `SceneManager.cambiando`.
  - Teclas: acción `mapa` (M, Tab) y `ui_cancel` para cerrar. En Android, `NOTIFICATION_WM_GO_BACK_REQUEST` abre o cierra el mapa.
- `capitulos/cap1/mapa_cap1.json` (GENERADO, va al repo):
```json
{"version": 1, "salas": {"c1_e2_sendero": {"rect": [0,-256,2560,400], "offset": [592,0], "nombre": "Sendero de Umbravia"}},
 "puertas": [{"sala": "c1_e2_sendero", "id": "izq", "pos": [14,-60], "hacia": "c1_e1_cabana"}],
 "checkpoints": [{"sala": "c1_e2_sendero", "id": "cp_e2_entrada", "pos": [110,-2]}]}
```
- **Disposición** (en la herramienta): BFS desde `SALA_INICIAL`. Para una conexión A.der→B.izq: `B.offset.x = A.offset.x + A.rect.end.x − B.rect.position.x + 32`; `B.offset.y = A.offset.y + (A.puerta.y − B.puerta.y)`. Para arriba/abajo, lo análogo en el eje y. `"offset_mapa"` en los datos sustituye el cálculo. Altura mínima del rect: 256.

## 3. Cambios por archivo existente

| Archivo | Qué tocar | Tarea |
|---|---|---|
| project.godot `[autoload]` (l.22-26) | Añadir después de `Audio`: `Mundo="*res://sistemas/mundo/mundo.gd"` y `Partida="*res://sistemas/partida/partida.gd"` (en ese orden). En `[application]`: `config/quit_on_go_back=false` | T0 |
| sistemas/estado_juego/estado_juego.gd | 2.1 | T0 |
| sistemas/estado_juego/atajos_teclado.gd | `_asegurar("mapa", [_tecla(KEY_M), _tecla(KEY_TAB)])` | TB |
| sistemas/scene_transition/scene_manager.gd | 2.2 | T0 |
| sistemas/capitulos/director_escena.gd | 2.6 | T0 |
| personajes_scenes/personaje_BASE/personaje_base.gd | `revivir()` (2.9), solo añadido | TA |
| UI_interfaces/.../entrada.gd:9 | valor por defecto → `res://UI_interfaces/scenas_inicio_juego/menu_principal/menu_principal.tscn` (entrada.tscn no lo sobrescribe, comprobado) | TA |
| capitulos/cap1/escenas/fin_capitulo.gd:13 | tras `_guardar_progreso()`: `Partida.al_completar_capitulo(1)` | TA |
| sistemas/hud/hud.gd | en `_construir()`, tras `_construir_zona_superior()`: `_construir_mapa()` (minimapa + botón «Mapa» + `PantallaMapa` como hijo de `_raiz` fuera de `_contenido`). `mostrar_jefe` oculta el minimapa y `ocultar_jefe` lo vuelve a mostrar | TB |
| sistemas/recoleccion/ingrediente_pickup.gd | persistencia (5.C2) | TC |
| director_e1_cabana.gd | 5.C1 | TC |
| director_e2_sendero.gd, director_e3_bosque.gd, director_e4_lumenar.gd, director_e5_plaza.gd | 5.C1 | TC |
| door.gd, spawn_point.gd, oleada_enemigos.gd, guardian_velo.gd, todos los .tscn | **no se tocan** | — |

## 4. Tareas

Orden: **T0** (secuencial) → **TA ∥ TB ∥ TC** (en paralelo, sin archivos compartidos) → **TF** (integración).
Todas las pruebas nuevas van en `capitulos/cap1/pruebas/`, con prefijo propio, y usan el patrón `_chk(cond, texto)` de `capitulos/cap1/jefe/prueba_jefe.gd`. Imprimen `OK:`/`FALLO:` y terminan con `get_tree().quit(1 if fallos else 0)`.
Todas fijan **`Partida.ruta_guardado = "user://pruebas/partida.json"`** antes de nada, para no pisar la partida del usuario.

### T0 — Base y contratos (1 implementador, primero)
Archivos: project.godot, estado_juego.gd, scene_manager.gd, director_escena.gd, NUEVOS `sistemas/mundo/mundo.gd`, `sistemas/mundo/puerta_sala.gd`, `capitulos/cap1/mundo_cap1.gd`, `sistemas/partida/partida.gd` (**stub** con toda la API de 2.7), `capitulos/cap1/pruebas/prueba_base.tscn/.gd`.
Pasos:
1. Implementar 2.1, 2.2, 2.3 (con `preparar_sala` completo), 2.4, 2.5 y 2.6.
2. Stub de Partida: firmas completas; `reaparecer()` → `EstadoJuego.reintentar_escena()`; `autoguardar`/`guardar` sin hacer nada.
3. Prueba `prueba_base.gd`:
   - (a) Carga e2 con `SceneManager.change_scene(e2, "inicio")` y espera `escena_lista`. Comprueba: `Mundo.sala_actual == "c1_e2_sendero"`, existe un `PuertaSala` "izq" con `habilitada == false` (sala no completa), director `paso == "caminar"` al cabo de 1 s, `EstadoJuego.habilidades == ["ataque_basico","dash"]`.
   - (b) `EstadoJuego.marcar_hecho("c1_e2_sendero","completa")`, `EstadoJuego.desbloquear_habilidades(["habilidad_1"])` y `change_scene(e2, "desde_e3")`. Comprueba: jugador a menos de 4 px de x=2400; `habilidades` contiene `habilidad_1`; puerta "izq" habilitada.
   - (c) Spawn inexistente → cae a "inicio" con un warning.
Verificación: `godot --headless --path /home/cachy/aetheria res://capitulos/cap1/pruebas/prueba_base.tscn --quit-after 3000; echo $?` → 0. Además, comprobación base sin errores.
**Hasta que TC aplique los cambios de los directores, la primera pasada no cambia** (la puerta de vuelta existe pero está bloqueada; `_habilidades_efectivas` da lo mismo de antes).

### TA — Guardado, checkpoints y menú (después de T0)
Archivos propios: `sistemas/partida/partida.gd` (completo), `sistemas/partida/punto_guardado.gd/.tscn`, `UI_interfaces/scenas_inicio_juego/menu_principal/menu_principal.gd/.tscn`, `entrada.gd:9`, `personaje_base.gd` (solo `revivir`), `fin_capitulo.gd:13`, `capitulos/cap1/pruebas/prueba_guardado.tscn/.gd`, `capitulos/cap1/pruebas/captura_menu.tscn/.gd`.
Pasos:
1. Partida completa según 2.7 (formato, escritura atómica, .bak, .corrupto, migración, notificaciones, `reaparecer`).
2. PuntoGuardado según 2.8. La `.tscn` es mínima (raíz Area2D + script); el resto se construye en `_ready`.
3. `revivir()` en PersonajeBase.
4. **Menú principal** (Control construido por código, tema `res://sistemas/ui_tema/tema_aetheria.tres`, `ZonaSegura.vincular`, filtro Nearest, botones de al menos 64 px de alto):
   - Título «AETHERIA».
   - **Continuar**: desactivado si `!hay_partida()`. Debajo, `resumen()`: «Bosque marchito · 0:30:34». Si es incompatible: «Partida de una versión más nueva».
   - **Nueva partida**: si hay partida, panel propio de confirmación «Se perderá la partida guardada. ¿Continuar?».
   - **Salir**: solo si no es `OS.has_feature("mobile")`.
   - `Hud.desactivar()` en `_ready`; `grab_focus` en el primer botón activo. En Android, «atrás» → `get_tree().quit()`.
5. `entrada.gd:9` → menú. `fin_capitulo.gd` → `Partida.al_completar_capitulo(1)`.

Verificación (`prueba_guardado.gd`, headless):
1. Ida y vuelta: rellenar flags, ingredientes, desbloqueadas y visitadas; `activa = true`; `guardar()` → true; `reiniciar`; `cargar()` → true; diccionarios iguales.
2. Corrupción: escribir `"{roto"` en la principal → `cargar()` true (desde .bak). Corromper ambos → false; existe `.corrupto`; `hay_partida()` false.
3. Versión 99 → `cargar()` false y `resumen().incompatible`.
4. Reaparición suave: e2 con `completa`; mover al jugador encima de `cp_e2_entrada`; esperar 0.3 s; teleportar a x=800; `jugador.morir()`; esperar 3 s. Comprobar: misma instancia de `current_scene`, `!is_dead`, `vida_actual == vida_maxima`, |x−110| < 8.
5. Reaparición dura: e3 sin `completa`; tocar `cp_e3_entrada`; `morir()`; esperar `escena_lista`. Comprobar: instancia de escena distinta, jugador en el cp, `director.paso` reiniciado.
6. Pausa: `Partida.notification(Node.NOTIFICATION_APPLICATION_PAUSED)` → el archivo existe y `posicion.sala == Mundo.sala_actual`.

Captura (con ventana, no headless): `godot --path /home/cachy/aetheria res://capitulos/cap1/pruebas/captura_menu.tscn --resolution 1600x720` guarda `user://capturas/menu.png` con `get_viewport().get_texture().get_image().save_png()` tras 1 s y sale. Ruta real: `~/.local/share/godot/app_userdata/AETHERIA/capturas/`. Revisar: botones legibles, zona segura y Continuar desactivado sin partida.

### TB — Mapa y minimapa (después de T0; en paralelo con TA/TC)
Archivos propios: `sistemas/mapa/{rect_sala,datos_mapa,dibujo_mapa,minimapa,pantalla_mapa}.gd`, `capitulos/cap1/escenas/herramientas/generar_mapa.gd`, `capitulos/cap1/mapa_cap1.json`, `sistemas/hud/hud.gd`, `sistemas/estado_juego/atajos_teclado.gd`, `capitulos/cap1/pruebas/prueba_mapa.*`, `capitulos/cap1/pruebas/captura_mapa.*`.
Pasos:
1. `rect_sala.gd` y la herramienta `generar_mapa.gd` (extends SceneTree).
   - **Ojo (comprobado):** en `_init()` los autoloads no existen y las escenas fallan al compilar. Hay que hacer el trabajo en `process_frame.connect(_generar, CONNECT_ONE_SHOT)`.
   - Lee `mundo_cap1.gd`, instancia cada sala sin añadirla al árbol, calcula el rect y la posición de las puertas `existente` (`raiz.get_node(path)`), aplica la disposición de 2.10 y escribe el JSON.
   - Modo `-- --comprobar`: termina con código 1 si el JSON no coincide.
   - Comando: `godot --headless --path /home/cachy/aetheria -s res://capitulos/cap1/escenas/herramientas/generar_mapa.gd`
2. `datos_mapa.gd`, `dibujo_mapa.gd`, `minimapa.gd` y `pantalla_mapa.gd` según 2.10. Solo lectura de `Mundo.visitadas`, `Mundo.checkpoints_activados` y `Mundo.sala_actual`; redibujo con `Mundo.descubrimiento_cambiado` y `sala_entrada`.
3. hud.gd: `_construir_mapa()` (minimapa arriba a la derecha con margen 14, botón «Mapa» de 56×56 debajo), ocultar el minimapa con el jefe y añadir `PantallaMapa`. En modo cine se oculta solo porque cuelga de `_contenido`.
4. Atajo `mapa`.

Verificación:
- Herramienta: el JSON tiene 5 salas; e2.rect = [0,-256,2560,400]; los offsets.x crecen e1<e2<…<e5; ningún par de rects se solapa; `--comprobar` → 0.
- `prueba_mapa.gd` (headless):
  1. Visitadas {e1,e2}; cargar e2.
  2. `Input.action_press("mapa")` y un frame → `get_tree().paused` y `PantallaMapa.visible`. Otra vez → cerrado y sin pausa.
  3. Con `DialogueManager.start_dialogue(...)` activo, el mapa no se abre.
  4. `datos_mapa.a_mapa("c1_e2_sendero", Vector2(100,0))` = offset + (100,0).
- Capturas (con ventana): `captura_mapa.tscn` guarda `minimapa_e2.png` y `mapa_e2.png`, y con `ZonaSegura.simulada = Vector4(40,0,40,0)` `mapa_notch.png`. Revisar: sala actual con borde dorado, e3 punteada con «?» y nada tapado por el notch.

### TC — Backtracking en directores y piezas (después de T0; en paralelo con TA/TB)
Archivos propios: los 5 `director_e*.gd`, `sistemas/recoleccion/ingrediente_pickup.gd`, NUEVO `sistemas/mundo/persistente.gd`, `capitulos/cap1/pruebas/prueba_backtracking.*`.
Los checkpoints (TA) se tratan como opcionales: usar siempre `Mundo.habilitar_punto(...)`, que tolera null.

**C1. Directores.** Los números de línea son del archivo actual.

- **e1 (director_e1_cabana.gd)**
  - `_ready` l.27-30: **quitar** el bloque `if EstadoJuego.reintentando ... else: EstadoJuego.reiniciar()` (pasa a `Partida.nueva_partida`).
  - l.31: `_negro.color.a = 0.0 if completa() else 1.0`.
  - `secuencia()` al principio: `if completa(): _modo_libre(); return`.
  - Tras `_habilitar_puerta()` (l.69): `completar()` y `Mundo.habilitar_punto("cp_cabana", true)`.
  - `_modo_libre()`: `_habilitar_puerta()` (pone `_listo`, con lo que AvisoPuerta ya no salta) y `Mundo.habilitar_punto("cp_cabana", true)`. Sin objetivo ni indicación. Los 5 interactuables siguen dando sus frases.
- **e2**
  - `secuencia()` al principio: `if completa(): _modo_libre(); return`.
  - `_modo_libre()`: `%BloqueoSalida.queue_free()`, `%Salida.monitoring = true`, `paso = "libre"`.
  - Al final (tras l.86): `completar()`.
- **e3**
  - Igual que e2. `_modo_libre()`: `%BloqueoArbol.queue_free()`, `%InteractuarArbol.habilitado = false`, `%InteractuarRaiz.habilitado = false`, `%BloqueoSalida.queue_free()`, `%Salida.monitoring = true`, `paso = "libre"`.
  - Al final (tras l.82): `completar()`.
  - `_process` (desaturación) no cambia.
- **e4**
  - `secuencia()`: después de asignar `_cam_paneo`/`_tienda`, `if completa(): _modo_libre(); return`.
  - `_modo_libre()`: `_tienda.habilitado = false`. Si **no** está el flag `c1_jefe_derrotado`, aplicar el apagón al instante: `luces_ciudad` con modulate.a = 0.04, `runas` con visible = false, `corrientes` → `apagar(0.01)`, `automatas` → `detener()`. Con el jefe derrotado, Lumenar se queda iluminada (estado de la escena).
  - En la primera pasada, antes de `ir_a(escena_siguiente)` (l.33): `completar()`. La transición automática a e5 se mantiene; la puerta "der" solo sirve en modo libre.
- **e5** (sustituir el cuerpo de `secuencia()` l.44-63 por esto; el resto de funciones no cambia)
```gdscript
func secuencia() -> void:
	await esperar(0.8)
	if not is_inside_tree(): return
	if hecho("epilogo"):
		_estado_libre(); return
	if hecho("jefe"):                        # p. ej. app cerrada durante el epílogo
		_estado_tras_jefe()
		await _epilogo(); return
	if not (hecho("despojados") or EstadoJuego.flags.get("e5_despojados_hechos", false)):
		await _fase_despojados()
		if not is_inside_tree(): return
		marcar("despojados"); EstadoJuego.flags["e5_despojados_hechos"] = true
		EstadoJuego.guardar_instantanea(); Partida.autoguardar("e5_despojados")
	else:
		_estado_tras_jefe(false)             # = rama else actual: barrera oculta, civiles ocultos en la huida
	await _pelea_jefe()
	if not is_inside_tree(): return
	marcar("jefe"); EstadoJuego.flags["c1_jefe_derrotado"] = true
	EstadoJuego.guardar_instantanea(); Partida.autoguardar("e5_jefe")
	await _epilogo()
```
  - `_estado_tras_jefe(energia_apagada := true)`: barrera oculta; civiles ocultos en `_destino_huida`; si `energia_apagada`, `_apagar_energia(true)`.
  - `_estado_libre()`: barrera y grieta ocultas; civiles visibles en `_casa`; `Mundo.habilitar_punto("cp_e5_fuente", true)`; sin Kaelen.
  - En `_epilogo()` justo antes de `SceneManager.change_scene(SIGUIENTE, "")` (l.271): `marcar("epilogo"); completar()`.
  - e5 deja `bloquear_atras_hasta_completar = true`: la puerta izquierda solo se abre después del capítulo.

**C2. IngredientePickup persistente** (sistemas/recoleccion/ingrediente_pickup.gd):
```gdscript
var _clave := ""
# al principio de _ready():
if owner != null and Mundo.existe(Mundo.id_de_escena(owner)):   # colocado en la sala, no soltado en ejecución
	_clave = "pickup/" + str(owner.get_path_to(self))
	if EstadoJuego.hecho(Mundo.id_de_escena(owner), _clave):
		queue_free(); return
# en _on_body_entered, tras agregar_ingrediente:
if _clave != "": EstadoJuego.marcar_hecho(Mundo.id_de_escena(owner), _clave)
```
Los drops y las corrientes del jefe (owner null) no cambian. `_esperar_plantas` de e2 ya ignora los nodos `is_queued_for_deletion`.

**C3. `persistente.gd`** (Node genérico para enemigos sueltos en el futuro; Cap1 no lo usa porque sus enemigos salen de oleadas y las oleadas se cubren con `completa`): `@export var reaparece := false`. En `_ready`, si el hecho `enemigo/<ruta del padre>` existe y `!reaparece` → `get_parent().queue_free()`. Si no, al recibir `get_parent().enemigo_muerto` → `marcar_hecho`.

**C4 (opcional, al final). Atajo «Círculo de runas» e5 ↔ e1:** `sistemas/mundo/portal_runas.gd` (PuertaSala con `requiere_flag = "atajo/circulo_runas"` y un Interactuable). En e5 (x≈1340, junto a Fuente_1340) se activa interactuando si está `c1_jefe_derrotado` → `EstadoJuego.flags["atajo/circulo_runas"] = true`. En e1 (x≈20) aparece apagado hasta entonces. Los datos van en `mundo_cap1.gd` como `"portales"` (lo añade TC; avisar a TB para que el JSON dibuje una línea discontinua).

Verificación (`prueba_backtracking.gd`, headless, `Partida.activa = false`):
1. Preparar todos los `completa` + `c1_e5_plaza/epilogo` + `c1_jefe_derrotado`. Cargar e5 en "inicio".
2. Recorrido de vuelta: poner al jugador en la puerta "izq" → esperar `escena_lista` → comprobar la sala, que el jugador está a menos de 8 px del spawn `desde_*` y que durante 2 s no hay diálogo, objetivo visible ni cambio de cámara. Repetir hasta e1.
3. En cada sala comprobar:
   - e4: `_tienda.habilitado == false`.
   - e3: `%Salida.monitoring`, `!has_node("%BloqueoSalida")` y `Oleada1.enemigos` vacío.
   - e2: `Planta1` ausente si se había preparado `pickup/Plantas/Planta1`.
   - e1: `_negro.color.a == 0` y `_listo`.
4. Recorrido de ida e1→e5 por las puertas de la escena: en e5 la barrera está oculta, los civiles visibles, la grieta oculta y no se cambia a c1_fin en 5 s.
5. Regresión: estado limpio y cargar e2 → puerta "izq" bloqueada y `paso == "caminar"` a 1 s.
6. e5 con `jefe` sin `epilogo` → en menos de 4 s `DialogueManager.is_active` (c1_e5_tras_jefe).
7. Pickup: e2 sin completar, recoger Planta1 (jugador encima), salir y volver a cargar → Planta1 no está.

### TF — Integración y APK (después de TA, TB y TC)
1. Comprobación base + todas las pruebas: `for p in prueba_base prueba_guardado prueba_mapa prueba_backtracking; do godot --headless --path /home/cachy/aetheria res://capitulos/cap1/pruebas/$p.tscn --quit-after 4000 || echo FALLO $p; done`. Volver a pasar `capitulos/cap1/jefe/prueba_jefe.tscn`.
2. Recorrido manual (PC): Nueva partida → e1…e5 → c1_fin → menú → Continuar → plaza libre → volver a la cabaña → descansar → cerrar la ventana → Continuar (en la cabaña).
3. `git -C /home/cachy/aetheria diff --stat -- '*.tscn'` → solo archivos nuevos de esta tarea; ningún .tscn existente modificado.
4. APK (preset existente en export_presets.cfg): en el móvil probar el minimapa, el botón de mapa, «atrás», mandar la app a segundo plano a mitad de e3 y matarla → Continuar.

## 5. Riesgos y casos límite

| Caso | Qué pasa / cómo se cubre |
|---|---|
| Muerte durante un diálogo | `reaparecer` → `skip_dialogue()` (como hoy) → recarga dura (la sala no está libre). |
| Muerte en el jefe | La sala no está completa → recarga dura en `cp_e5_entrada` (= spawn "inicio", x 380). Con `despojados` ya marcado y en la instantánea, va directo a la intro del jefe, igual que hoy. `definitiva` no se queda porque no está en `desbloqueadas`. |
| Jefe ya derrotado al volver a e5 | `epilogo` → `_estado_libre()`: no se instancia el Guardián ni se vuelve a c1_fin. Con `jefe` sin `epilogo` se repite solo el epílogo. |
| Guardar en mitad de una cinemática | Solo se escriben hechos cerrados y `posicion` = spawn de entrada. Al continuar, la secuencia de esa sala empieza desde el principio. Los checkpoints interactuables están desactivados en cine o diálogo. |
| Pausa en Android a mitad de un cambio de sala | Se guarda `SceneManager.destino`, no la sala que se está liberando. |
| App matada mientras escribe | tmp + rename + .bak. |
| Guardado de una versión antigua o más nueva | Migración en cadena; si es más nueva, no se carga ni se sobrescribe sin confirmación. |
| Sala o spawn renombrados en el futuro | Sala desconocida → cabaña. Spawn desconocido → "inicio" con warning. |
| Rebote en las puertas (aparecer encima) | Armado de PuertaSala (0.5 s y sin solaparse). Spawns de datos lejos de las áreas (e1 `desde_e2` en 370, puerta en 452). |
| Doble cambio de escena (puerta + muerte, o director + puerta) | Guarda `SceneManager.cambiando`. |
| e1 ya no reinicia el estado | `EstadoJuego.reiniciar()` solo en Nueva partida. Lanzar e1 con F6 parte de un estado vacío, que es equivalente. |
| Pruebas que pisan la partida real | `activa = false` por defecto y `ruta_guardado` de pruebas. |
| Reaparición suave con el sprite congelado | `revivir()` llama a `animated_sprite.play()` (morir puede haber hecho `pause`). |
| Habilidades al volver atrás | Unión con las desbloqueadas. En la primera pasada da lo mismo que hoy. Con `["__ninguna"]` se respeta (no hay combate en la cabaña ni en Lumenar). |
| Minimapa tapa la barra del jefe | Se oculta con `mostrar_jefe`. |
| Rendimiento en móvil | Minimapa a 10 Hz, ≤ 16 partículas por checkpoint, mapa precalculado (no se instancian salas). |
| Herramienta de mapa en `_init` | Los autoloads no existen todavía: trabajar en el primer `process_frame` (comprobado). |
| El usuario edita una sala y cambia su tamaño | Regenerar el JSON. `--comprobar` en TF lo detecta. |
| La `y` de las puertas de e4 | El suelo de e4 está más alto (rect desde −64). Confirmar con la captura y ajustar en `mundo_cap1.gd`. |

## 6. Fuera por ahora
- Varias ranuras de guardado, nube y menú de ajustes (el audio ya se guarda en audio.cfg).
- Viaje rápido entre checkpoints, zoom/arrastre con pellizco en el mapa (ahora se ajusta a pantalla) y siluetas de tiles en el mapa (ampliación posible: rejilla reducida del `Suelo` en el JSON).
- Habilidades que abren zonas nuevas (doble salto, etc.), enemigos que reaparecen fuera de oleadas (`persistente.gd` queda preparado) y conexión al Capítulo 2 (e5 «der» reservada).
- Sonido propio de checkpoint (usar `sello_astral`; pedir permiso antes de descargar nada).
- Colocar puertas o checkpoints en el editor: es opcional y los nodos manuales con el mismo id sustituyen a los de datos.
