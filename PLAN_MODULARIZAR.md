# Plan de modularización (ningún .gd > 100 líneas)

## Reglas
- Máx. 100 líneas por script. Un archivo = una responsabilidad.
- Módulos como `RefCounted`/`Node` con `class_name`, creados desde el script principal: **no hay que tocar escenas** (el usuario edita .tscn a mano). Solo se añade nodo hijo si es imprescindible.
- Comunicación por señales o referencia al "dueño"; sin rutas frágiles.
- El script original conserva su nombre, ruta y API pública (otras escenas/scripts lo usan).
- Tipado estático, estilo del proyecto, `gdlint` limpio.
- Un archivo cada vez: modularizar → `godot --headless --import` + prueba del sistema → gdlint → commit propio (`git commit` con mensaje "Modulariza X").
- Respaldo: etiqueta `antes-de-modularizar` (git tag) antes del primero.
- Fuera de alcance (solo herramientas de generación/pruebas, ya sin uso en juego): `herramientas/`, `pruebas/`, `auditar_escenas.gd`, `generar*.gd`, `e2_e3_generar.gd`. Se dejan para el final y opcionales.

## Orden (de más dependido/crítico a hoja)
Fase A — Núcleo de personajes
1. personajes/base/personaje_base.gd (940)
2. personajes/reinos/lumenar/vespera/vespera.gd (242)
3. mecanica_definitiva_vespera.gd (327), mecanica_habilidad1_vespera.gd (318), bola_fuego_arte.gd (313), sello_astral.gd, mecanica_ataque_vespera.gd, mecanica_dash_vespera.gd
4. personajes/base/camara_base.gd (142), mecanica_ataque_raija.gd (159)

Fase B — Enemigos
5. goblin.gd (468), imp_magico.gd (461)

Fase C — Jefa
6. capitulos/cap1/jefe/guardian_velo.gd (952)
7. punto_vulnerable.gd, plataformas_luz.gd

Fase D — Sistemas
8. sistemas/hud/hud.gd (846)
9. sistemas/mapa/pantalla_mapa.gd (499), dibujo_mapa.gd (467)
10. sistemas/dialogue_system: dialogue_box.gd (362), dialogue_manager.gd (276)
11. sistemas/audio/audio.gd (306), partida/partida.gd (295), scene_manager.gd (219), pausa.gd, punto_guardado.gd, director_escena.gd, titulo_cine.gd, juice, mundo, estado_juego, virtual_joystick, nube, ingrediente_pickup, puerta_sala

Fase E — Escenas y menú
12. director_e5_plaza.gd (474), director_e1..e4
13. ui/inicio_juego/menu_principal: fondo_mistico.gd (383), menu_principal.gd (318), menu_opciones.gd (278), ornamento.gd
14. piezas_e4/corriente_arcana.gd

Fase F — Opcional: herramientas y pruebas.

## Seguimiento
Marca cada uno al terminar: `[x]`.
- [x] personaje_base (343: exports; 13 módulos)
- [x] vespera.gd (89; 6 módulos)
- [x] mecanica_definitiva_vespera.gd (99; 5 módulos)
- [x] mecanica_habilidad1_vespera.gd (90; 4 módulos)
- [x] bola_fuego_arte.gd (98; 4 módulos)
- [x] sello_astral.gd (76; 2 módulos)
- [x] mecanica_dash_vespera.gd (60; 1 módulo)
- [x] mecanica_ataque_vespera.gd (100; 2 módulos: vespera_ataque_disparo, vespera_ataque_anim) — pruebas guardado/backtracking/jefe OK
- [x] camara_base.gd (90; 1 módulo: camara_limites) — prueba backtracking OK
- [x] mecanica_ataque_raija.gd (86; 2 módulos: raija_ataque_visual, raija_onda_corte) — gdlint OK
- [x] goblin.gd (87; 8 módulos: goblin_ia, movimiento, huida, ataque, dano, efectos, animacion, deteccion) — bosque/guardado/backtracking OK, gdlint OK
- [x] imp_magico.gd (83; 8 módulos: imp_ia, persecucion, ataque, dano, muerte, efectos, animacion, deteccion) — bosque/guardado/backtracking OK, gdlint OK
- [x] guardian_velo.gd (100; 22 módulos en capitulos/cap1/jefe/guardian_velo/{config,visual,animacion,entrada,fases,ataques,efectos}) — prueba_jefe (auto), guardado, backtracking, mapa OK; gdlint sin avisos nuevos
- [x] hud.gd (98; class_name HudPrincipal; 21 módulos en sistemas/hud/{nucleo,jugador,objetivo,jefe,accion,mapa,cine,arte}; scripts previos movidos con git mv) — guardado/backtracking/mapa/jefe OK, captura revisada
- [x] pantalla_mapa.gd (95; 20 módulos en sistemas/mapa/pantalla/{nucleo,construccion,camara,entrada,dibujo}) — prueba_mapa, guardado, backtracking, enemigos_bosque OK; captura antes/después idéntica; gdlint limpio
- [x] dibujo_mapa.gd (63; fachada estática con la misma API; 13 módulos en sistemas/mapa/dibujo/{recursos,sala,grande}) — prueba_mapa, guardado, backtracking OK; captura revisada; gdlint limpio
- [x] director_e5_plaza.gd (60; class_name DirectorE5Plaza; 20 módulos en capitulos/cap1/escenas/plaza/{nucleo,suelo,despojados,jefe,epilogo}; _guardian y _casa se mantienen por prueba_backtracking) — backtracking (recorre e5 con jefe y epílogo), guardado OK; captura de la plaza revisada; gdlint limpio
