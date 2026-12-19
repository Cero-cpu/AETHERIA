# bosque_marchito (rehecho 2026-12-18)
Todo el arte de esta carpeta se rehizo sprite por sprite con PixelLab (IA, create_image_pro, imagen ancla de estilo)
y se escaló x3 con vecino más cercano (píxel nativo 3x3). Mismos nombres y dimensiones que antes.

- parallax_bosque_1..5.png: capas del bosque marchito (1 cielo/bruma, 2 ruinas lejanas en bruma, 3 troncos secos
  lejanos con base de bruma, 4 árboles secos grandes, 5 zarzas del frente). 1 y 2 se hicieron seamless con script PIL
  (crossfade en el empalme); 3, 4 y 5 vienen con la fila inferior 100% opaca.
- parallax_bruma.png: bandas de bruma generadas por código (ruido periódico), usadas 2 veces en parallax_bosque_marchito.tscn.
- Props (arbol_gigante, arbusto, rama_*, hongo_*, roca, planta, grietas...): candidatos PixelLab elegidos a mano;
  hongos y roca reajustados de tono a azul pálido con PIL; arbol_gigante con bordes difuminados (copa recortada por el lienzo).
- Suelo: capitulos/cap1/arte/texturas/tiles/bosque_marchito_{a,b,tierra}.png repintados con PIL sobre las formas del atlas
  anterior (piedra gris-azulada, tierra oscura, raíces secas colgando).
- tileset_*.png no existen en esta carpeta marchito (los usa el bosque verde).
