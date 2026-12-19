# bosque (Umbravia)
Escala: originales x3 nearest, recoloreados a la paleta del juego (teal/violeta/indigo).
- tileset_bosque.png: hoja, tile 48x48 px (16 px x3). Suelo con cesped teal: tiles de arriba/centro en x=288..528,y=96..192.
- tileset_tronco_gigante.png: hoja de troncos/raices/huecos de arbol gigante, tile 48x48.
- tileset_bosque_b.png: hoja complementaria (cuevas, tablones, lamparas), tile 48x48.
- parallax_bosque_1..5.png: capas de lejos (1 cielo/luna) a cerca (5 siluetas). Se repiten en horizontal. 1,2,5 son 1008x576; 3 (576x720) y 4 (1152x720) con fondo transparente arriba y base opaca hasta el borde inferior (sin arboles flotando). REGENERADAS el 2026-12-18 con IA (PixelLab, Pro Flash + pixflux), a resolucion nativa (x3 nearest); costuras de repeticion elegidas por busqueda de corte. Version marchita en ../bosque_marchito (misma composicion; originales anteriores no se guardan en el repo, estan en git).
- arbol_gigante, arbol_casa, arbusto, rama_*, raices, hongo_*, planta, roca, enredadera, cartel: props sueltos (origen sugerido: base).
Jugadora de referencia: Vespera (~140 px de alto).
- 2026-12-18 ronda 2: capa 5 rehecha (pinos altos / arboles secos, pixflux), costura de la capa 4 retocada, tonos de 3-5 subidos; offsets recalculados en parallax_bosque*.tscn (marchito +32 en y). Siluetas pasa a z_index 0 (con -1 quedaba detras del cielo y no se veia).

## Ronda 3 (2026-12-18): bosque estilo oscuro y frio + fondo editable (WYSIWYG)
- Paleta: indigo / verde-gris apagado. Valor por profundidad: lejos claro y brumoso -> cerca casi negro. Acento unico: hongos luminosos cian y cristales. Marchito = misma composicion en gris-azul ceniza (con las capas 1-5; la capa 2 solo la usa la escena marchita).
- arbol_gigante.png (verde y marchito): rehecho con IA, 639x669 (nativo 213x223 x3), origen en la base-centro (319.5, 669), raices simetricas tocando el borde inferior.
- Para mover el fondo: mueve el nodo Fondo (o cada capa Parallax2D) en el editor. La posicion Y que ves en el editor es la del juego
  (Fondo.y + scroll_offset.y + sprite.y); todas las capas tienen scroll_scale.y = 1.
- Solo el eje X conserva parallax (scroll_scale.x < 1): las texturas se repiten en horizontal, asi que su desfase X no importa.
- No dejes el editor con una copia vieja de parallax_bosque.tscn: si sale 'archivo modificado en disco', pulsa Recargar (no Guardar).

## Ronda 4 (2026-12-18): bosque verde rehecho (violeta-teal, estilo mockup del usuario)
- Todos los sprites rehechos con PixelLab (ver LICENCIA.txt), mismas dimensiones y origen que antes. planta.png (helecho) tambien cambia (misma medida 108x108; la usa ingrediente_pickup.gd).
- Capas: 1 = valle brumoso violeta (sin luna, repite sin costura por mezcla tramada); 2 = bruma de colinas (capa Parallax2D 'Bruma' nueva en parallax_bosque.tscn); 3 = pinos en 3 planos de profundidad; 4 = 3 arboles gigantes (envoltura horizontal = sin costura); 5 = siluetas de helechos/arboles (no la usa la escena todavia).
- parallax_bosque.tscn ahora ademas tiene: Bruma (capa 2), Rayos (rayos_luz.png, mezcla aditiva) y Luciernagas (CPUParticles2D). Los offsets de las capas 1,3,4 no se tocaron (ya cuadraban con el suelo: base de las capas ~ y=+12 respecto al suelo).
- Suelo: bosque_tierra.png (80x32; fila 0 = tierra con piedras, fila 1 = cesped), bosque_a.png (islas de tierra) y bosque_b.png regenerados. tileset_bosque*.png no los usa ninguna escena (sin tocar).
