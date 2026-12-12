# AUDITORÍA visual y de capas — Capítulo 1

Generada por `capitulos/cap1/arte/herramientas/auditar_escenas.gd` (solo lectura; JSON equivalente en `capitulos/cap1/arte/auditoria.json`) + barrido visual con capturas en el scratchpad (`aud_<escena>_<n>.png`, 1152x648, zoom 2.6; 3.2 en cabaña).

## Método y reglas
- Las escenas se instancian sin entrar al árbol (no corren directores). Se miden: base de cada sprite = fila más baja con alpha ≥ 0.25 transformada a mundo; suelo = colisión de tiles (capa física 0) y, solo como apoyo, StaticBody2D de props.
- Flota: hueco > 4 px; hundido: > 6 px dentro del suelo (superficie = techo del bloque sólido contiguo). También se compara contra el arte del tile (suelo visual).
- Exentos (no se miden como flotantes): halos/luces/materiales aditivos, runas, nubes, partículas, colgantes de techo, ventanas/toldos de pared, fondos, objetos pequeños sobre muebles y piezas apiladas sobre muebles/troncos.
- Z: Vespera = z 5 (`Personaje` z=5); decoración con z efectivo ≥ 5 se marca. Tabla de alturas (px mundo, Vespera=39): barril 22-40, mesa 18-34, silla 18-34, caja 14-40, caldero 18-36, estantería 45-90, puerta 55-95, farol 40-75, farol alto 60-110, puesto 45-100, fuente 30-110, hongo 6-34, planta 6-45, arbusto 14-50, vela 4-18, árbol 80-400, árbol gigante 150-700 (±15 %). Es una tabla estimada: ajústala si el diseño quiere farolas grandes.
- Resultado importante: **con las escenas actuales el nivel está bien asentado**: ningún árbol/planta supera 4 px de hueco ni 6 px de hundimiento contra los tiles; los problemas reales son de escala, un par de z, orden de dibujo y de lectura visual.

## Resumen

| Escena | Nodos | escala_desproporcionada | escala_externa_no_tercio | hundido | orden_invertido | z_delante_de_vespera | Total |
|---|---|---|---|---|---|---|---|
| E1 Cabaña | 84 | 2 | 0 | 2 | 2 | 0 | 6 |
| E2 Sendero | 96 | 0 | 5 | 0 | 0 | 1 | 6 |
| E3 Bosque marchito | 102 | 0 | 11 | 1 | 1 | 0 | 13 |
| E4 Lumenar | 83 | 10 | 0 | 0 | 0 | 0 | 10 |
| E5 Plaza | 78 | 15 | 0 | 0 | 2 | 0 | 17 |
| **Total** | 443 | 27 | 16 | 3 | 5 | 1 | 52 |

## Los 10 problemas más visibles
1. **Farolas sobredimensionadas** (E4: 6 nodos, E5: 9): 108 px (farol) y 128 px (farol alto) = 2.8-3.3x Vespera. Confirmado en capturas. Sugerencia: `scale *= 0.7` (farol → ~75 px) y `*= 0.86` (alto → ~110 px) si se quiere una escala más humana.
2. **Fuentes de plaza** (E4 `Fuente`, E5 `Fuente_900/1340`): 148 px = 3.8x Vespera. `scale *= 0.74` (→110 px).
3. **Puestos de mercado** (E4 `PuestoMercado`, E5 `Puesto_250/520/1580/1830`): 119 px = 3x Vespera; `scale *= 0.84`. Confirmado.
4. **`PilaCajas`** E4 x≈1265: 68 px (1.74x Vespera); `scale *= 0.59`. Confirmado.
5. **`ArbustoCriatura`** E2 x≈470: z efectivo 6 (delante de Vespera, que va a 5) sin marcar como primer plano; la tapa al pasar. Si es la emboscada, dejarlo; si no, `z_index = 1`.
6. **Runas flotantes de E5** (9 nodos `Runas/Runa_N/Flota`, círculos con cruz) parecen ventanas redondas sueltas sobre fachadas/toldos. Solo lectura visual (no es un fallo de colocación).
7. **Banda translúcida de borde recto a y≈-18** (capa `Siluetas` de `ParallaxBosque`, E2/E3, todo el recorrido) y vacío verde plano en x<120 y x>2560: se lee como "repisa" tras las plantas.
8. **`VelaSuelo`** E1 x≈14: 34 px (0.87x Vespera) frente a 4-18 px esperados; y **`Tintero`** E1 16 px (esperado 3-10). `scale *= 0.5`.
9. **`HongoTenue3`** E3 x≈1168: 17 px dentro del bloque de un escalón (pegado al borde): `position.x` 12 px a la izquierda o `position.y -= 17` si se quiere sobre el escalón.
10. **NPC sobre cubierta de toldo** E4 x≈650, y≈-70: los habitantes parecen flotar encima de la tienda (no es decoración; revisar spawn del NPC).
Menores: `Corteza*3` de la cabaña hundidas 13.5 px (ocultas por el suelo); 16 arbustos externos con escala 0.093 (fuera de 0.15-0.5, se ven bien); 7 `orden_invertido` entre props del mismo z (solo `Cajas_*` vs `Puesto_*` y `Raiz*` vs `Corteza*`).


## E1 Cabaña (`c1_e1_cabana`)

Nodos decorativos analizados: 84 · sólidos de tile: 231 · problemas: 6 · exentos: {"colgante de techo/viga": 12, "efecto/flotante por diseño (material aditivo = luz)": 22, "fondo": 1, "montado en pared": 2}

z efectivo (histograma): `{"-1": 1, "-2": 12, "-4": 2, "-5": 4, "0": 44, "1": 9, "2": 7, "3": 5}`

### Hallazgos automáticos

| Nodo (ruta) | Tipo | Sev. | Posición (base x,y) | Valor medido | Sugerencia |
|---|---|---|---|---|---|
| `sprites/Props/VelaSuelo` | escala_desproporcionada | alta | (14.0, 0.0) | alto 34.0 px (0.87× Vespera); rango esperado 4–18 px (vela) | scale *= 0.53 (≈ alto 18 px) |
| `sprites/Props/SobreMesa/Tintero` | escala_desproporcionada | media | (256.0, -20.0) | alto 16.0 px (0.41× Vespera); rango esperado 3–10 px (tintero) | scale *= 0.62 (≈ alto 10 px) |
| `sprites/Troncos/CortezaIzq3` | hundido | media | (-24.2, 13.5) | 13.5 px dentro del suelo (base y=13.5, superficie y=0.0) | C1E1Cabana/sprites/Troncos/CortezaIzq3.position.y -= 13.5 |
| `sprites/Troncos/CortezaDer3` | hundido | media | (455.7, 13.5) | 13.5 px dentro del suelo (base y=13.5, superficie y=0.0) | C1E1Cabana/sprites/Troncos/CortezaDer3.position.y -= 13.5 |
| `sprites/Troncos/RaizIzq` | orden_invertido | baja | (-9.5, 1.0) | mismo z (-2) que C1E1Cabana/sprites/Troncos/CortezaIzq3 y solape; se dibuja ENCIMA pese a tener la base más arriba (y 1 vs 14) | Mover C1E1Cabana/sprites/Troncos/RaizIzq antes que C1E1Cabana/sprites/Troncos/CortezaIzq3 en el árbol, o z_index distinto / y_sort_enabled en el contenedor |
| `sprites/Troncos/RaizDer` | orden_invertido | baja | (442.5, 1.0) | mismo z (-2) que C1E1Cabana/sprites/Troncos/CortezaDer3 y solape; se dibuja ENCIMA pese a tener la base más arriba (y 1 vs 14) | Mover C1E1Cabana/sprites/Troncos/RaizDer antes que C1E1Cabana/sprites/Troncos/CortezaDer3 en el árbol, o z_index distinto / y_sort_enabled en el contenedor |

### Observaciones visuales

Capturas `aud_c1_e1_cabana_0..5.png` (zoom 3.2, cámara y=-60).
- No se ve ninguna planta/prop flotando: estanterías, caldero, mesa, silla, barril y cajas apoyan sobre el suelo de tablones; la caja apilada (`CajaApilada`, x≈402) está sobre `Cajas` y es un apilado válido. Frascos, taza, libro y tintero sobre la mesa asientan bien. **Los hallazgos de flotante/hundido de la primera pasada (Corteza*) se descartaron: son paneles de pared apilados.**
- `Troncos/CortezaIzq3` y `CortezaDer3` (hundido 13.5 px): se confirma que la pieza baja de la pared pasa por debajo de la fila de suelo, pero queda tapada por el TileMapLayer (z 0 > z -2), no se ve. Sin impacto visual.
- `Props/VelaSuelo` (x≈14) y `VelaMesa`/`VelaCaldero`: la vela de suelo es un candelabro alto (34 px, 0.87x Vespera) mucho más alto que las de mesa; se ve correcto como candelero pero es la pieza más desproporcionada de la cabaña. El `Tintero` (16 px) se ve algo grande junto a la taza.
- Las `PlantasColgantes` y raíces de techo cuelgan de arriba de forma coherente (exentas).
- Fuera de la caja de paredes (x<-24 y x>456) se ve el vacío gris/fondo de pared; los muros invisibles (`MuroIzq/MuroDer`) lo ocultan al jugar. No hay props tapando a Vespera.
- Confirmado visualmente: nada de lo automático (solo los hundidos de Corteza, no visibles).


## E2 Sendero (`c1_e2_sendero`)

Nodos decorativos analizados: 96 · sólidos de tile: 1508 · problemas: 6 · exentos: {"colgante de techo/viga": 4, "efecto/flotante por diseño (material aditivo = luz)": 26}

z efectivo (histograma): `{"-2": 7, "1": 88, "6": 1}`

### Hallazgos automáticos

| Nodo (ruta) | Tipo | Sev. | Posición (base x,y) | Valor medido | Sugerencia |
|---|---|---|---|---|---|
| `sprites/Decoracion/ArbustoCriatura` | z_delante_de_vespera | alta | (470.0, 2.0) | z efectivo 6 ≥ jugador 5 (z_local=6) | z_index = 1 (z efectivo 1, detrás de Vespera) |
| `sprites/Decoracion/Arbusto5` | escala_externa_no_tercio | baja | (1117.1, -14.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/Arbusto18` | escala_externa_no_tercio | baja | (2055.5, -14.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/Arbusto19` | escala_externa_no_tercio | baja | (2456.6, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/Arbusto20` | escala_externa_no_tercio | baja | (692.7, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoCriatura` | escala_externa_no_tercio | baja | (470.0, 2.0) | textura externa (×3) con escala (0.107, 0.107), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |

### Observaciones visuales

Capturas `aud_c1_e2_sendero_0..12.png` (zoom 2.6, cámara y=-80; paso 221 px).
- No se detectan árboles ni plantas flotando: `ArbolGigante*`, `Hongo*`, `Raices*`, `Arbusto*`, `RamaSeca*` apoyan en el césped (todos con -1..-4 px de hundimiento, dentro de tolerancia). Los orbes luminosos (`hongo_luminoso.png`, 16-27 px) tienen la base en el suelo; leen como burbujas pero están apoyados.
- Hallazgos automáticos de la primera pasada (`Hongo18`, `Arbusto20`, `TroncoCaido`, x≈655-692, "hundido 23 px") **son falsos positivos**: el collider `TroncoCaido/Colision` (top y=-22) se tomó por suelo. Visualmente están delante del tronco caído, bien asentados (captura 3). Corregido en la herramienta.
- `Decoracion/ArbustoCriatura` (x≈470, z=6): se dibuja DELANTE de Vespera (z 5). Visualmente en la captura 2 el arbusto tapa a Vespera al pasar. Probablemente intencionado (emboscada), pero no está marcado como primer plano.
- Banda horizontal con borde recto a y≈-18 (pantalla y≈485) recorre TODO el nivel (capturas 0-12): es el plano oscuro de la capa `Siluetas` (parallax_bosque_5.png) del `ParallaxBosque`; su borde superior queda a ~18 px por encima del suelo y se lee como una "repisa" translúcida detrás de plantas y troncos. En x<120 y x>2560 (sin suelo) llena el vacío con ese verde oscuro plano (capturas 0 y 12): zona vacía.
- Plataformas finas flotantes a y≈-60 (x≈1409-1519 y otras): son tiles de plataforma, apoyadas en nada por diseño.
- Confirmado visualmente: ArbustoCriatura (z delante). Escala externa fuera de rango (5 arbustos a 0.093): se ven de tamaño correcto (no problema real).


## E3 Bosque marchito (`c1_e3_bosque_marchito`)

Nodos decorativos analizados: 102 · sólidos de tile: 3038 · problemas: 13 · exentos: {"colgante de techo/viga": 8, "efecto/flotante por diseño (material aditivo = luz)": 23}

z efectivo (histograma): `{"-1": 1, "-2": 7, "1": 94}`

### Hallazgos automáticos

| Nodo (ruta) | Tipo | Sev. | Posición (base x,y) | Valor medido | Sugerencia |
|---|---|---|---|---|---|
| `sprites/Decoracion/HongoTenue3/Sprite2D` | hundido | alta | (1167.8, -15.0) | 17.0 px dentro del suelo (base y=-15.0, superficie y=-32.0) | C1E3BosqueMarchito/sprites/Decoracion/HongoTenue3.position.y -= 17.0 |
| `sprites/Decoracion/Arbusto0` | escala_externa_no_tercio | baja | (110.6, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/Arbusto1` | escala_externa_no_tercio | baja | (576.2, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/Arbusto4` | escala_externa_no_tercio | baja | (64.0, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM7` | escala_externa_no_tercio | baja | (1066.3, -30.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM8` | escala_externa_no_tercio | baja | (1839.5, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM9` | escala_externa_no_tercio | baja | (935.8, -14.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM12` | escala_externa_no_tercio | baja | (772.2, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM22` | escala_externa_no_tercio | baja | (1319.4, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM25` | escala_externa_no_tercio | baja | (2320.4, -14.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM26` | escala_externa_no_tercio | baja | (1680.3, -14.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/ArbustoM33` | escala_externa_no_tercio | baja | (715.3, 2.0) | textura externa (×3) con escala (0.093, 0.093), fuera de 0.15-0.5 (regla 0.333) | scale = (0.3333, 0.3333) salvo que el tamaño sea intencionado |
| `sprites/Decoracion/RocaM13` | orden_invertido | baja | (1736.3, -14.0) | mismo z (1) que C1E3BosqueMarchito/sprites/Decoracion/HongoAM10 y solape; se dibuja ENCIMA pese a tener la base más arriba (y -14 vs 2) | Mover C1E3BosqueMarchito/sprites/Decoracion/RocaM13 antes que C1E3BosqueMarchito/sprites/Decoracion/HongoAM10 en el árbol, o z_index distinto / y_sort_enabled en el contenedor |

### Observaciones visuales

Capturas `aud_c1_e3_bosque_marchito_0..12.png` (zoom 2.6, cámara y=-80).
- Mismo comportamiento que E2: ningún árbol/planta flotando; los props se asientan en la hierba/escalones (gap -1..-4 px). Las plantas "marchitas" (arbustos blancos con espinas, hongos grises) están todas apoyadas.
- `Decoracion/HongoTenue3` (x≈1168, y base -15): el sprite pisa el borde de un escalón (superficie -32): hundido 17 px según tiles, visualmente el orbe queda pegado al borde derecho del escalón (captura 5, px 735,455). Marginal.
- Misma banda translúcida con borde recto a y≈-18 que en E2 (capturas 0-12) y vacío verde oscuro plano en x<120 y x>2560.
- Las copas de los árboles gigantes pasan del verde a gris de forma gradual (shader de marchitar) sin cortes; el tinte no afecta a las plataformas: la hierba del suelo sigue verde brillante en capturas 4-6 mientras la decoración ya está gris (inconsistencia cromática, no de capas).
- `RocaM13` / `HongoAM10`: orden de dibujo con mismo z; no se aprecia error.
- Confirmado visualmente: nada de lo automático salvo el borde del escalón (HongoTenue3).


## E4 Lumenar (`c1_e4_lumenar`)

Nodos decorativos analizados: 83 · sólidos de tile: 404 · problemas: 10 · exentos: {"colgante de techo/viga": 1, "efecto/flotante por diseño (halo, runa, nube, partícula...)": 8, "efecto/flotante por diseño (material aditivo = luz)": 39, "montado en pared": 3}

z efectivo (histograma): `{"-1": 15, "-2": 5, "-3": 2, "0": 43, "2": 16, "4": 2}`

### Hallazgos automáticos

| Nodo (ruta) | Tipo | Sev. | Posición (base x,y) | Valor medido | Sugerencia |
|---|---|---|---|---|---|
| `Ciudad/Mobiliario/PilaCajas` | escala_desproporcionada | alta | (1265.0, 0.0) | alto 68.0 px (1.74× Vespera); rango esperado 14–40 px (caja) | scale *= 0.59 (≈ alto 40 px) |
| `Ciudad/Mobiliario/FarolAltoEntrada1/Sprite2D` | escala_desproporcionada | media | (-67.5, 0.0) | alto 128.0 px (3.28× Vespera); rango esperado 60–110 px (farol_alto) | scale *= 0.86 (≈ alto 110 px) |
| `Ciudad/Mobiliario/FarolAltoEntrada2/Sprite2D` | escala_desproporcionada | media | (52.5, 0.0) | alto 128.0 px (3.28× Vespera); rango esperado 60–110 px (farol_alto) | scale *= 0.86 (≈ alto 110 px) |
| `Ciudad/Mobiliario/Farol1/Sprite2D` | escala_desproporcionada | media | (300.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `Ciudad/Mobiliario/FarolAlto2/Sprite2D` | escala_desproporcionada | media | (782.5, 0.0) | alto 128.0 px (3.28× Vespera); rango esperado 60–110 px (farol_alto) | scale *= 0.86 (≈ alto 110 px) |
| `Ciudad/Mobiliario/Farol2/Sprite2D` | escala_desproporcionada | media | (1040.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `Ciudad/Mobiliario/Fuente/Sprite2D` | escala_desproporcionada | media | (900.0, 0.0) | alto 148.0 px (3.79× Vespera); rango esperado 30–110 px (fuente) | scale *= 0.74 (≈ alto 110 px) |
| `Ciudad/Mobiliario/Farol3/Sprite2D` | escala_desproporcionada | media | (1235.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `Ciudad/Mobiliario/FarolMercado/Sprite2D` | escala_desproporcionada | media | (1465.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `Tienda/PuestoMercado/Sprite2D` | escala_desproporcionada | media | (1560.5, 0.0) | alto 119.0 px (3.05× Vespera); rango esperado 45–100 px (puesto) | scale *= 0.84 (≈ alto 100 px) |

### Observaciones visuales

Capturas `aud_c1_e4_lumenar_0..11.png` (zoom 2.6; x desde -640 a 1740).
- Suelo: la acera empieza en x≈-300 y termina en x≈1550. A la izquierda/derecha solo hay vacío azul oscuro con una "terraza" de fondo a y≈-47 (capturas 0-1 y 11): zonas vacías sin colisión, no accesibles si los límites funcionan.
- Farolas (`Farol*`, `FarolAlto*`, `FarolMercado`): 108-128 px = 2.8-3.3x Vespera: se ven claramente más altas que las puertas (~58 px). Coherente con una ciudad "grande", pero es la desproporción más repetida.
- `Tienda/PuestoMercado` (119 px, 3x) y `Mobiliario/Fuente` (148 px, 3.8x) idem. `PilaCajas` (x≈1265, 68 px = 1.74x Vespera) sí se ve como un montón de cajas más alto que ella.
- Toldos (`Toldos/ToldoA/B/C`): en la primera pasada marcados como flotantes (11-20 px sobre el suelo); visualmente son toldos de pared con patas hasta el suelo; **falsos positivos, reclasificados como montaje en pared**.
- Dos habitantes (NPC) se ven de pie sobre la cubierta de un toldo/mostrador a y≈-64..-75 (capturas 5-6, x≈650): no es decoración pero parece un NPC mal colocado ("flotando" sobre la tienda).
- Los halos de ventanas/farolas y la línea de corrientes (onda cian en x 300-1500, y≈-10) están correctos; el árbol-metálico de la plaza (hojas verdes sobre tubos) se apoya bien.
- Confirmado visualmente: escala de farolas/puesto/fuente/pila de cajas; no se confirma nada de flotante.


## E5 Plaza (`c1_e5_plaza`)

Nodos decorativos analizados: 78 · sólidos de tile: 1410 · problemas: 17 · exentos: {"efecto/flotante por diseño (halo, runa, nube, partícula...)": 9, "efecto/flotante por diseño (material aditivo = luz)": 36}

z efectivo (histograma): `{"-2": 6, "0": 72}`

### Hallazgos automáticos

| Nodo (ruta) | Tipo | Sev. | Posición (base x,y) | Valor medido | Sugerencia |
|---|---|---|---|---|---|
| `sprites/Props/Farol_200/Sprite2D` | escala_desproporcionada | media | (200.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `sprites/Props/Farol_430/Sprite2D` | escala_desproporcionada | media | (430.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `sprites/Props/Farol_700/Sprite2D` | escala_desproporcionada | media | (700.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `sprites/Props/Farol_1060/Sprite2D` | escala_desproporcionada | media | (1060.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `sprites/Props/Farol_1520/Sprite2D` | escala_desproporcionada | media | (1520.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `sprites/Props/Farol_1790/Sprite2D` | escala_desproporcionada | media | (1790.0, 0.0) | alto 108.0 px (2.77× Vespera); rango esperado 40–75 px (farol) | scale *= 0.69 (≈ alto 75 px) |
| `sprites/Props/FarolAlto_330/Sprite2D` | escala_desproporcionada | media | (332.5, 0.0) | alto 128.0 px (3.28× Vespera); rango esperado 60–110 px (farol_alto) | scale *= 0.86 (≈ alto 110 px) |
| `sprites/Props/FarolAlto_1220/Sprite2D` | escala_desproporcionada | media | (1222.5, 0.0) | alto 128.0 px (3.28× Vespera); rango esperado 60–110 px (farol_alto) | scale *= 0.86 (≈ alto 110 px) |
| `sprites/Props/FarolAlto_1660/Sprite2D` | escala_desproporcionada | media | (1662.5, 0.0) | alto 128.0 px (3.28× Vespera); rango esperado 60–110 px (farol_alto) | scale *= 0.86 (≈ alto 110 px) |
| `sprites/Props/Puesto_250/Sprite2D` | escala_desproporcionada | media | (250.5, 0.0) | alto 119.0 px (3.05× Vespera); rango esperado 45–100 px (puesto) | scale *= 0.84 (≈ alto 100 px) |
| `sprites/Props/Puesto_520/Sprite2D` | escala_desproporcionada | media | (520.5, 0.0) | alto 119.0 px (3.05× Vespera); rango esperado 45–100 px (puesto) | scale *= 0.84 (≈ alto 100 px) |
| `sprites/Props/Puesto_1580/Sprite2D` | escala_desproporcionada | media | (1580.5, 0.0) | alto 119.0 px (3.05× Vespera); rango esperado 45–100 px (puesto) | scale *= 0.84 (≈ alto 100 px) |
| `sprites/Props/Puesto_1830/Sprite2D` | escala_desproporcionada | media | (1830.5, 0.0) | alto 119.0 px (3.05× Vespera); rango esperado 45–100 px (puesto) | scale *= 0.84 (≈ alto 100 px) |
| `sprites/Props/Fuente_900/Sprite2D` | escala_desproporcionada | media | (900.0, 0.0) | alto 148.0 px (3.79× Vespera); rango esperado 30–110 px (fuente) | scale *= 0.74 (≈ alto 110 px) |
| `sprites/Props/Fuente_1340/Sprite2D` | escala_desproporcionada | media | (1340.0, 0.0) | alto 148.0 px (3.79× Vespera); rango esperado 30–110 px (fuente) | scale *= 0.74 (≈ alto 110 px) |
| `sprites/Props/Cajas_560/CajaApilada` | orden_invertido | baja | (556.0, -30.0) | mismo z (0) que C1E5Plaza/sprites/Props/Puesto_520/Sprite2D y solape; se dibuja ENCIMA pese a tener la base más arriba (y -30 vs 0) | Mover C1E5Plaza/sprites/Props/Cajas_560/CajaApilada antes que C1E5Plaza/sprites/Props/Puesto_520/Sprite2D en el árbol, o z_index distinto / y_sort_enabled en el contenedor |
| `sprites/Props/Cajas_1610/CajaApilada` | orden_invertido | baja | (1606.0, -30.0) | mismo z (0) que C1E5Plaza/sprites/Props/Puesto_1580/Sprite2D y solape; se dibuja ENCIMA pese a tener la base más arriba (y -30 vs 0) | Mover C1E5Plaza/sprites/Props/Cajas_1610/CajaApilada antes que C1E5Plaza/sprites/Props/Puesto_1580/Sprite2D en el árbol, o z_index distinto / y_sort_enabled en el contenedor |

### Observaciones visuales

Capturas `aud_c1_e5_plaza_0..9.png` (zoom 2.6; sin Director/HUD).
- Todos los edificios, farolas, puestos y cajas están apoyados en la acera y=0; no hay props flotando ni hundidos.
- Escala: las 9 farolas, 4 puestos y 2 fuentes salen sobredimensionadas respecto a Vespera (2.8-3.8x), igual que en E4 (confirmado visualmente).
- Los 9 `Runas/Runa_N/Flota` (círculos con cruz, 19 px, y=-60..-116) flotan por diseño pero **se leen como ventanas redondas sueltas** delante de fachadas y de toldos (capturas 1-8, p.ej. x≈650,y≈-116 y x≈1010,y≈-88 sobre el toldo del puesto 1580): a primera vista son "sprites mal colocados". Sugerencia de diseño: añadir halo/rotación o reducir opacidad.
- Se ve permanentemente el arco blanco de `Arena/Barrera` (shader e5_barrera) en x≈100-450 y x≈1500-1900 y copos/pétalos blancos enormes (partículas) porque se quitó el Director; las partículas parecen demasiado grandes (~30-40 px) pero no son un problema de capas.
- Vespera siempre por delante de decoración (z 0 < 5). `Cajas_560`/`Cajas_1610` con orden invertido respecto a `Puesto_*`: las cajas apiladas tapan el mostrador (correcto visualmente).
- Final de nivel: suelo hasta x≈1935 y empieza en x≈-80; más allá vacío azul oscuro.
- Confirmado visualmente: escala de farolas/puestos/fuentes; runas parecidas a ventanas flotantes (hallazgo visual nuevo).
