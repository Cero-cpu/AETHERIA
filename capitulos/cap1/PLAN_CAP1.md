# Plan: Capítulo 1 «El despertar del Velo»

Guion: /home/cachy/Descargas/Capitulo 1.txt (latin1 → `iconv -f latin1 -t utf-8`).
Assets externos: /home/cachy/aetheria/assets_externos/cap1/ (+ LICENCIAS.md).

## Decisiones tomadas
1. El logo (entrada.gd:9) lleva directo a `res://capitulos/cap1/escenas/c1_e1_cabana.tscn`. scena1.tscn queda como zona de pruebas, sin tocar.
2. Kaelen (cuerpo), comerciante, habitantes: arte provisional (silueta / recolor / pack externo).
3. Sello Astral se AÑADE a la Habilidad 1 (Chasquido) de forma permanente, cooldown 4 s.

## Hallazgos que el plan corrige
- Goblin (goblin.gd:312,319) e Imp (imp_magico.gd:443) llaman `body.recibir_dano(dano, global_position)` con 2 args, pero `PersonajeBase.recibir_dano(cantidad)` (personaje_base.gd:471) acepta 1 → error en runtime.
- El dash no da invulnerabilidad.
- Bloqueo de entrada solo con `DialogueManager.is_active` (personaje_base.gd:213-219), sin gravedad → flota si el diálogo empieza en el aire.
- Acciones táctiles: `ataque_basico`, `salto`, `dash`, `habilidad_1`, `habilidad_definitiva`. Falta `interactuar` (DialogueTrigger usa ui_accept = salto).
- Habilidad 1 sin cooldown.
- Retratos: carpeta `portraits/Vespera` con mayúscula → id `"Vespera"` en JSON. Kaelen `"kaelen"`. Hablante fuera de `scene_characters` = solo nombre sin retrato (comerciante, habitante).
- Expresiones Vespera: confundida, contenta, coqueta, encantada, enojada, incomoda, pensativa, seductora, seria, sonriente, sonrojada, sorpresa, sssh, atenta_sonrojada (evitar `no _entiende`). Kaelen: neutral, serena, pensativa, duda, dudosa, inquieta, desafiante, molesta, alarmada, confiada, sorprendida, normal. Comprobar con `ls`.
- Cámara: camara_base.gd:15 fuerza `zoom = target_zoom` (2.6) en _ready; el director ajusta el zoom por escena sin tocar vespera.tscn.
- Recursos: NPC base `personajes_scenes/NPCBASE/npcBase.tscn`, `Lumenar/LumenarNPCS/smarka.tscn`; golem en `Sylvaneth/enemigos/golem/spritesheet/Mecha-stone Golem 0.1/PNG sheet`. Goblin e Imp tienen `signal enemigo_muerto`, grupo `enemigos`, `recibir_dano(c, origen)`, `aplicar_stun(d)`.
- Línea base: `godot --headless --path /home/cachy/aetheria --quit` sale limpio.

## REGLA: no tocar escenas del usuario
No regenerar ni sobrescribir scena1.tscn, vespera.tscn, Nivel_Base.tscn ni otras escenas existentes. Cambios en scripts compartidos: aditivos y compatibles. Comprobar al final:
`git -C /home/cachy/aetheria diff --stat -- "scenasBASE" "personajes_scenes/POR REINOS/Lumenar/vespera/vespera.tscn"` → vacío.

## ESCALA DEL MUNDO (corrección)
Vespera mide ≈39 px de alto en coordenadas de mundo (celda 162 × 0.4 × 0.6). Assets externos están ×3 (tile 48): usarlos a escala 1/3 (= tile 16 px en mundo). Zoom de cámara: 2.6 general, 3.2 cabaña, 2.0 arena del jefe. NPCs (civil.gd altura_mundo) ≈40. Distancias del plan en px (radio del sello 90, imán 120, etc.) se reinterpretan a esta escala: dividir aprox. entre 2.5 si se ven enormes.

## 1. Mapa de escenas (`res://capitulos/cap1/escenas/`)
Todas las jugables HEREDAN de `scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn` como scena1.tscn:468 (copiar su cabecera). Cada una: instancia vespera.tscn bajo `Personaje`, `SpawnPoint` id `"inicio"`, TileMapLayer en grupo `tilemap` (la cámara toma límites de ahí), nodo `Director` con su script.

| Archivo | Guion | Contenido | Sale a |
|---|---|---|---|
| c1_e1_cabana.tscn | Esc 1 | interior en raíces, 5 interactuables, puerta | e2 |
| c1_e2_sendero.tscn | Esc 2 | sendero luminoso, parallax, 3 plantas, tutorial, oleada 3 criaturas | e3 |
| c1_e3_bosque_marchito.tscn | Esc 3 | desatura izq→der, árbol, 2 oleadas corruptas, raíz plateada | e4 |
| c1_e4_lumenar.tscn | Esc 4 | colina+paneo, calle con NPC/autómatas, tienda con comerciante | e5 |
| c1_e5_plaza.tscn | Esc 5+6 | plaza ≈3 pantallas, barrera, civiles, 3 Despojados, arena jefe, epílogo Kaelen | fin |
| c1_fin.tscn | Cierre | Control con rótulos, botón Continuar | entrada.tscn |

Cada director termina con `SceneManager.change_scene(siguiente, "inicio")`. Si hay `Door`, el director la desactiva (`monitoring=false` + `StaticBody2D` `BloqueoSalida`) hasta cumplir el objetivo.
Duración objetivo ≈22 min.

## 2. Habilidades guion ↔ mecánicas
| Guion | Mecánica | Añadir |
|---|---|---|
| Movimiento/salto | PersonajeBase | emitir `accion_ejecutada("salto")` en perform_jump (~l.531) |
| Proyectil Arcano | ataque básico (mecanica_ataque_vespera.gd) | solo nombre en tutorial/HUD |
| Esquiva Etérea | dash (mecanica_dash_vespera.gd) | invulnerable durante is_dashing |
| Sello Astral + control de área | habilidad_1 (mecanica_habilidad1_vespera.gd) | mantener stun radial Y crear `SelloAstral` en el suelo delante: radio 90 px, 3 s, reaplica `aplicar_stun(0.4)` cada 0.25 s a grupo `enemigos` dentro, cadenas Line2D a cada atrapado. Cooldown 4 s |
| Recolección mágica | — | DropIngredientes + IngredientePickup con imán |
| Convergencia Etérea | definitiva (mecanica_definitiva_vespera.gd) | bloqueada hasta fase 3 del jefe; se carga con 4 «corrientes»; director escucha `accion_ejecutada("habilidad_definitiva")` |

Desbloqueo: e1 nada (centinela `["__ninguna"]`); e2 ataque+dash; e3 +habilidad_1; e4 sin combate; e5 todo menos definitiva (se activa en fase 3).

## 3. Sistemas nuevos (CONTRATO FIJO)

### 3.1 personaje_base.gd (aditivo)
1. Vars: `var entrada_bloqueada := false`, `var direccion_forzada := 0.0`, `var invulnerable := false`, `var acciones_permitidas: Array[String] = []` (vacío = todo), `@export var tiempo_invulnerable_tras_golpe := 0.7`, `signal accion_ejecutada(accion: String)`.
2. L471: `func recibir_dano(cantidad: float, _origen: Vector2 = Vector2.ZERO) -> void`; al inicio `if is_dead or invulnerable or is_dashing: return`. Tras golpe sin morir: invulnerable `tiempo_invulnerable_tras_golpe` con parpadeo de modulate.a (timer del árbol).
3. L213-219: condición `(dialogue_mgr and dialogue_mgr.get("is_active") == true) or entrada_bloqueada`; dentro: aplicar gravedad (copiar bloque ~260-263), `velocity.x = move_toward(velocity.x, direccion_forzada * max_speed * 0.45, ...)`, anim `run` si direccion_forzada≠0 si no `idle`, flip según dirección.
4. L236-240 antes de `comp.ejecutar_mecanica()`: `if not acciones_permitidas.is_empty() and not acciones_permitidas.has(comp.action_name): continue` y `accion_ejecutada.emit(comp.action_name)`.
5. L243: atajo de definitiva respeta el mismo filtro con `"habilidad_definitiva"`.
6. perform_jump: `accion_ejecutada.emit("salto")`.

### 3.2 Autoload EstadoJuego — sistemas/estado_juego/estado_juego.gd
```
signal ingredientes_cambiados(id: String, total: int)
signal habilidades_cambiadas(permitidas: Array[String])
var ingredientes: Dictionary
var flags: Dictionary
var habilidades: Array[String]   # [] = todas
func agregar_ingrediente(id: String, n := 1) -> void
func set_habilidades(lista: Array[String]) -> void   # emite y aplica acciones_permitidas a nodos del grupo "player"
func guardar_instantanea() / restaurar_instantanea()
func reintentar_escena() -> void   # restaurar + SceneManager.change_scene(current_scene.scene_file_path, "inicio")
```
_ready llama `AtajosTeclado.registrar()` (sistemas/estado_juego/atajos_teclado.gd, estático), añade al InputMap si faltan: ui_left/ui_right + A/D; salto = Espacio/W; ataque_basico = J / clic izq; dash = K / Shift; habilidad_1 = L; habilidad_definitiva = I; interactuar = E. (touch_button.gd:19 usa has_action, no choca.)

### 3.3 Autoload Hud — sistemas/hud/hud.tscn + hud.gd (CanvasLayer capa 20, oculto por defecto)
```
func activar(jugador) / desactivar()          # conecta vida_cambiada
func mostrar_objetivo(texto: String) / completar_objetivo()
func mostrar_indicacion(texto_pc: String, texto_movil: String, accion := "")   # pulsa el botón táctil de 'accion'
func ocultar_indicacion()
func mostrar_jefe(nombre: String, vida: float, vida_max: float) / actualizar_jefe(v, m) / ocultar_jefe()
func mostrar_carga_convergencia(actual: int, total: int)
func mostrar_boton_interactuar(objetivo: Node) / ocultar_boton_interactuar()   # botón táctil que llama objetivo.interactuar()
func modo_cine(activo: bool)   # franjas negras + oculta SistemaBotonesMobiles y HUD
func destello(color: Color, dur: float)
```
Contador de ingredientes (escucha EstadoJuego.ingredientes_cambiados). Oculta botones bloqueados (escucha habilidades_cambiadas; busca Controls con propiedad `action_name`). Estilo índigo/violeta, fuente pixel, Nearest.

### 3.4 DirectorEscena — sistemas/capitulos/director_escena.gd (`class_name DirectorEscena extends Node`)
```
var jugador: PersonajeBase                 # get_first_node_in_group("player")
@export var habilidades_iniciales: Array[String]
@export var zoom_camara := 2.0
func _ready()   # conecta DialogueManager.event_triggered -> _on_evento, jugador.personaje_murio -> _on_muerte; zoom; Hud.activar; EstadoJuego.set_habilidades; guardar_instantanea; await secuencia()
func secuencia() -> void      # virtual
func _on_evento(id: String)   # virtual
func dialogo(ruta: String) -> void   # start_dialogue + await dialogue_finished
func esperar(s: float) -> void
func cine(activo: bool)              # jugador.entrada_bloqueada + Hud.modo_cine
func caminar_hasta(x: float) -> void # direccion_forzada, tolerancia 6 px, timeout 5 s
func objetivo(texto) / objetivo_ok()
func ir_a(ruta: String)
func _on_muerte(): await esperar(1.5); EstadoJuego.reintentar_escena()
```
Comprobar `is_inside_tree()` tras cada await.

### 3.5 Piezas (sistemas/capitulos/, sistemas/recoleccion/, sistemas/interaccion/)
- efectos_cine.gd (estático): `sacudir(cam, intensidad, dur)`, `parpadear_grupo(arbol, grupo, veces)`, `tween_canvas_modulate(cm, color, dur)`.
- oleada_enemigos.gd (Node2D): `@export escenas: Array[PackedScene]`, spawns = hijos Marker2D, `signal oleada_completada`, `func iniciar()`; cuenta `enemigo_muerto` + `tree_exited`. Contrato duck typing de enemigo: grupo `enemigos`, `recibir_dano(c, origen)`, `aplicar_stun(d)`, `signal enemigo_muerto`.
- recoleccion/ingrediente_pickup.tscn/.gd (Area2D): `@export id, cantidad, textura`; flota; imán <120 px; al tocar `EstadoJuego.agregar_ingrediente` + texto flotante «+1 Musgo lunar». Sirve también para plantas a mano.
- recoleccion/drop_ingredientes.gd (Node hijo de enemigo): `@export tabla: Dictionary {id: prob}`; escucha `get_parent().enemigo_muerto`, instancia pickup (call_deferred).
- interaccion/interactuable.gd (extends dialogue_trigger.gd): `interaction_key = "interactuar"`, `signal interactuado(id)`, `@export id`; entra/sale jugador → Hud.mostrar/ocultar_boton_interactuar; `func interactuar()` → trigger_dialogue() + emit; icono «E» flotante.
- capitulos/cap1/npcs/civil.gd (Node2D + AnimatedSprite2D): `huir(hacia_x)`, `volver(a_x)`. No reciben daño.

### 3.6 Enemigos (capitulos/cap1/enemigos/)
- criatura_salvaje.tscn: hereda goblin.tscn, tinte teal leve, DropIngredientes (mandrágora/musgo lunar).
- venas_plateadas.gdshader: uniforms intensidad, color_vena (#C9D3E0), desaturacion, velocidad_pulso, oscurecer_ojos. fBm con bordes marcados pulsante sobre píxeles opacos, cuantizado a la cuadrícula de píxeles.
- criatura_corrupta.tscn: goblin + shader, vida ×1.5, daño ×1.25. imp_corrupto.tscn hereda Imp.
- despojado.tscn: goblin escala ×1.35, vida 90, desat 0.8, venas 1.0, persecución +20 %.

### 3.7 Jefe (capitulos/cap1/jefe/) — guardian_velo.tscn
Node2D fijo centro-derecha, 3-4× altura de Vespera. Visual: núcleo golem escala 3 + `capas_velo.gdshader` (glitch, aberración plateada, bandas); ~12 astillas Polygon2D orbitando; GPUParticles2D de runas (≤150 partículas).
`guardian_velo.gd`: `signal fase_cambiada(n)`, `signal derrotado`, `func iniciar()`, `@export vida_por_punto := 60`.
- Fase 1 Supervivencia (~35 s / 3 ciclos): invulnerable (chispas «inmune»). Ataques con aviso 0.6-0.8 s: onda_suelo.tscn (saltar/dash), fragmento_caida.tscn (5 con marcador), barrido.tscn (rayo alto/bajo).
- Fase 2 Debilitamiento: 3 punto_vulnerable.tscn (Area2D, grupo enemigos), escudados hasta `aplicar_stun()` → expuestos 4 s; `recibir_dano` solo expuestos. Ataques −30 % frecuencia.
- Fase 3 Convergencia: 4 corriente_magica.tscn (pickup id "corriente") altos/bajos; Hud.mostrar_carga_convergencia; con 4/4 habilitar habilidad_definitiva + indicación; director espera accion_ejecutada "habilidad_definitiva" → sello gigante, destello, disolución en runas plateadas, `derrotado`.
Barra HUD = suma vida de puntos. Morir en jefe: recarga e5 con `flags.e5_despojados_hechos = true` → salta a intro del jefe.

### 3.8 Personajes sin sprite
comerciante.tscn y habitante.tscn (npcs/) basados en npcBase.tscn con sprite del pack externo, o smarka recoloreado. Autómatas: pack o golem ×0.4 tinte dorado. Kaelen: kaelen_silueta.tscn (silueta alta a contraluz, PointLight2D, pulso plateado en el puño); primer plano del Puño: recorte del retrato de Kaelen en TextureRect a pantalla completa con viñeta.

## 4. Diálogos (sistemas/dialogue_system/dialogues/cap1/, UTF-8, texto literal del guion)
Formato actual + clave opcional `"event"` en una línea (dispara event_triggered al mostrarla). Añadir a characters.json: `comerciante` («Comerciante», #E0B866, pitch 1.1), `habitante` («Habitante», #A9C3D9, pitch 1.2).

| Archivo | Líneas | Eventos |
|---|---|---|
| c1_e1_vo.json | V.O. intro (Vespera seria) | — |
| c1_e1_frasco1.json | «Sin esencia lunar...» (pensativa) | — |
| c1_e1_frasco2.json | «Sin polvo de hada...» (incomoda) | — |
| c1_e1_recipiente.json | «Y esto... Bueno, prefiero no saber qué era» (confundida) | — |
| c1_e1_silla.json | «Fantástico. Otra excursión a Lumenar» (seria) | e1_sentarse |
| c1_e1_lista.json | «Espero que los comerciantes...» (sonriente) | — |
| c1_e1_puerta_pronto.json | «Primero, ver qué falta.» (pensativa) | — |
| c1_e2_ruidos.json | «Veamos...» (pensativa) · «No» (seria) · «Ni se te ocurra» (enojada) · «¡Qué modales!...» (enojada) | e2_salta_criatura antes de «¡Qué modales!» |
| c1_e2_fin.json | «Bueno, al menos alguien ha contribuido...» (contenta) | — |
| c1_e3_arbol.json | «Mmm... Qué curioso» · «Esto no parece una alteración natural» (pensativa) | e3_rugido al final |
| c1_e3_emboscada.json | «Ah. Y yo que pensaba que sería un paseo tranquilo» (incomoda) | — |
| c1_e3_marca.json | «...» (sorpresa) · «Definitivamente no estaba en mi lista de compras» (seria) | — |
| c1_e4_colina.json | «Ah, Lumenar...» (coqueta) | — |
| c1_e4_tienda.json | comerciante↔Vespera (sonriente/encantada/coqueta) · «¿Qué demonios...?» · «Oh, no» (sorpresa) · «Por favor, dime...» (incomoda) | e4_luces_parpadean en «¿Qué demonios», e4_estruendo en «Oh, no» |
| c1_e5_despojados.json | comerciante «¡Los Despojados!...» · «Bueno... parece que hoy tampoco...» (seria) · «Vamos, queridos...» (seductora) | e5_civiles_huyen en 1ª, e5_sello_cadenas antes de «Vamos» |
| c1_e5_grieta.json | «Ah... Eso sí que es nuevo» (sorpresa) · «No es posible...» (sorpresa) | e5_emerge_guardian entre ambas |
| c1_e5_convergencia.json | «¡Muy bien! ¡Ya he tenido suficiente por hoy!» (enojada) | — |
| c1_e5_tras_jefe.json | «Genial... Absolutamente genial» (incomoda) · «Una visita rápida...» (seria) · «Y ahora esto...» (pensativa) | e5_marca_muneca antes de la última |
| c1_e6_habitante.json | habitante «¡Nos has salvado! ¡Muchas gracias!» · Vespera «Sí, sí...» (sonriente) | — |
| c1_e6_kaelen.json | kaelen «Tú» (neutral) · «¿Sí?» (confundida) · «He observado lo que ocurrió aquí» (serena) · «Entonces espero...» (coqueta) · «Esa magia que utilizaste... No es habitual» (dudosa) · «Qué observadora» (sonriente) · «¿Quién eres realmente?» (desafiante) · «Solo alguien que vino a comprar ingredientes» (incomoda) | e6_kaelen_avanza antes de «¿Quién eres», e6_primer_plano_puno al final |

## 5. Secuencias de directores
- e1 (director_e1_cabana.gd, habilidades `["__ninguna"]`, zoom 3.0): negro + V.O. → fundido → objetivo «Revisa tus provisiones» → 5 interactuables (silla: `e1_sentarse` = tween hacia el asiento) → al ver frascos, recipiente, silla y lista: objetivo «Sal hacia Lumenar» → se activa la puerta (→e2). Si sale antes: c1_e1_puerta_pronto.
- e2 (["ataque_basico","dash"]): caminar_hasta + c1_e2_ruidos (e2_salta_criatura: criatura salta) → tutorial por pasos: moverse (>150 px), saltar tronco (accion "salto"), atacar objetivo ("ataque_basico"), dash bajo embestida ("dash") → oleada 3 criatura_salvaje → recoger 3 plantas → c1_e2_fin → salida.
- e3 (+habilidad_1): CanvasModulate según jugador.x (lavanda→gris) → árbol interactuable obligatorio: c1_e3_arbol → e3_rugido (sacudida) → c1_e3_emboscada → indicación Sello Astral → oleada 1 (3 corruptas) → indicación control de área → oleada 2 (2 corruptas + 1 imp corrupto, drops) → raíz plateada: zoom 4, partículas plateadas hacia Vespera, destello gris, c1_e3_marca → flags.marca_muneca = true → salida.
- e4 (sin combate): CamaraPaneo make_current, paneo 4 s sobre parallax de Lumenar, c1_e4_colina, vuelve cámara jugador → calle libre (NPC, autómatas con tween) → tienda interactuable c1_e4_tienda (e4_luces_parpadean: grupo luces_ciudad parpadea, grupo runas se apaga en secuencia, corrientes a gris; e4_estruendo: sacudida fuerte) → fundido → e5.
- e5/e6 (todo menos definitiva): si no flags.e5_despojados_hechos: barrera se rompe (disolución + destello) → c1_e5_despojados (e5_civiles_huyen → civil.huir(); e5_sello_cadenas → SelloAstral sobre Despojado 1) → objetivo «Derrota a los Despojados y protege a los habitantes» → oleada 3 despojado → flag. Intro jefe: c1_e5_grieta (e5_emerge_guardian: tween escala/opacidad, fuentes y runas apagadas) → golpe: jugador.velocity = (-500,-250) → zoom 1.6, límites de arena, Hud.mostrar_jefe, guardian.iniciar() → fase 3 con c1_e5_convergencia antes de la animación final → derrotado → c1_e5_tras_jefe (e5_marca_muneca) → fundido → e6: civiles.volver() + c1_e6_habitante → Kaelen entra por la derecha + c1_e6_kaelen (e6_primer_plano_puno) → negro → c1_fin.tscn.
- fin (fin_capitulo.gd): rótulos en fundido secuencial (VELMORPH / CAPÍTULO 1: EL DESPERTAR DEL VELO / «Algunas cosas es mejor dejarlas dormidas» / FIN DEL CAPÍTULO 1); flags.cap1_completado, ConfigFile user://progreso.cfg; botón Continuar → entrada.tscn.

## 6. Fases
- F0 base (secuencial): 3.1, estado_juego + atajos_teclado, director_escena, hud esqueleto con todas las funciones, autoloads EstadoJuego y Hud en project.godot (solo añadir líneas), cooldown + `_invocar_sello_astral()` vacío en mecanica_habilidad1_vespera.gd.
- F1 paralelo: A HUD completo · B piezas 3.5 · C shader + enemigos 3.6 · D sello_astral.tscn/.gd (en personajes_scenes/POR REINOS/Lumenar/vespera/, estilo proyectil_vespera.tscn) · E diálogos JSON · F TileSets y parallax por bioma.
- F2 escenas en paralelo (blockout primero, arte después). e5 deja Marker2D PosJefe y `await _pelea_jefe()`.
- F3 jefe.
- F4 integración: entrada.gd:9, recorrido completo, equilibrio, revisor, prueba táctil, comprobación de escenas intactas.

Verificación estándar: `godot --headless --path /home/cachy/aetheria --quit 2>&1 | grep -iE "error|parse"` vacío; escena concreta: `godot --headless --path /home/cachy/aetheria res://RUTA.tscn --quit-after 300 2>&1 | grep -i error`.

## 7. Riesgos
- PersonajeBase afecta a todos los personajes: valores por defecto neutros; probar scena1 tras F0.
- Escenas heredadas escritas a mano (formato 3, unique_id, parent_id_path): copiar cabecera de scena1.tscn y validar headless. Blockout mínimo y editable.
- awaits de autoload tras cambio de escena: comprobar is_inside_tree().
- Tamaños de tile distintos: TileSet propio por bioma.
- Rendimiento móvil del jefe: ≤150 partículas.

## ESTADO F0/F1 (hecho) — APIs reales
- Fase 0: personaje_base.gd (contrato 3.1), EstadoJuego, AtajosTeclado (preload, no class_name), DirectorEscena, Hud (autoloads). Grupo del jugador: "player".
- EfectosCine (estático): sacudir(cam, intensidad, dur), parpadear_grupo(tree, grupo, veces=3, terminar_visible=true) [await], tween_canvas_modulate(cm, color, dur)->Tween.
- OleadaEnemigos (Node2D): @export escenas: Array[PackedScene]; spawns = hijos Marker2D; iniciar(); signal oleada_completada.
- IngredientePickup (sistemas/recoleccion/ingrediente_pickup.tscn): @export id, cantidad, textura, radio_iman=60. Ids: mandragora, musgo_lunar, esencia_plateada, corriente.
- DropIngredientes (Node hijo del enemigo): @export tabla.
- Interactuable (sistemas/interaccion/interactuable.gd, extends dialogue_trigger.gd): @export id, habilitado, offset_icono, dialogue_path (vacío = solo señal); signal interactuado(id); interactuar(). Necesita un CollisionShape2D hijo (Area2D).
- Civil (capitulos/cap1/npcs/civil.tscn, comerciante.tscn, habitante.tscn): @export tipo, altura_mundo=40, velocidad; huir(hacia_x), volver(a_x), signal llego; grupo "civiles".
- Enemigos capitulos/cap1/enemigos/: criatura_salvaje.tscn, criatura_corrupta.tscn, imp_corrupto.tscn, despojado.tscn (grupo enemigos, signal enemigo_muerto, recibir_dano, aplicar_stun).
- SelloAstral (personajes_scenes/POR REINOS/Lumenar/vespera/sello_astral.gd): estática SelloAstral.invocar_en(posicion, al_suelo=false, duracion_s=3.0).
- Arte res://capitulos/cap1/arte/: tilesets/ts_{bosque,bosque_marchito,cabana,lumenar}.tres (tile 16, física capa 1, terrain set 0 «suelo»; ver informe en arte/ si hay LEEME); fondos/parallax_{bosque,bosque_marchito,lumenar}.tscn y fondo_cabana.tscn; props/*.tscn (origen base-centro; luces_ciudad, runas); muestras/muestra_*.tscn = REFERENCIA de cómo montar un nivel (cópialas).
  - Parallax2D: calibrado con suelo en y=0 y cámara de Vespera (TOPLEFT_Y=-363). Mantén el suelo principal de cada nivel en y≈0.
  - Herramienta generadora: capitulos/cap1/arte/herramientas/generar.gd.
- Assets brutos: assets_externos/cap1/ (×3; usar las texturas 1/3 de arte/texturas o scale 1/3).
- Zoom: 2.6 general, 3.2 cabaña, 2.0 jefe.
