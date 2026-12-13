# Iconos, casillas y flecha de continuar

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).
- `x3/` mismos archivos escalados x3 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x3 (16 px -> 48 px, como el mundo) o x2**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `icono_corazon.png` | 16x16 | - | Vida / favorito (16x16). |
| `icono_estrella.png` | 16x16 | - | Logro / favorito / calificacion (16x16). |
| `icono_engranaje.png` | 16x16 | - | Ajustes / opciones (16x16). |
| `icono_moneda.png` | 16x16 | - | Moneda / oro (16x16). |
| `icono_gema.png` | 16x16 | - | Gema teal (como el contador de fragmentos del HUD). |
| `icono_inventario.png` | 16x16 | - | Inventario / mochila (16x16). |
| `icono_diario.png` | 16x16 | - | Diario / misiones / lore (16x16). |
| `icono_flecha_abajo.png` | 16x16 | - | Flecha dorada abajo (16x16). |
| `icono_flecha_arriba.png` | 16x16 | - | Flecha dorada arriba (16x16). |
| `icono_flecha_izquierda.png` | 16x16 | - | Flecha dorada izquierda (16x16). |
| `icono_flecha_derecha.png` | 16x16 | - | Flecha dorada derecha (16x16). |
| `icono_triangulo_abajo.png` | 16x16 | - | Triangulo dorado hacia abajo (desplegables). |
| `icono_triangulo_derecha.png` | 16x16 | - | Triangulo dorado hacia la derecha (cursor de menu). |
| `icono_mas.png` | 16x16 | - | Mas / sumar (16x16). |
| `icono_exclamacion.png` | 16x16 | - | Aviso / mision nueva (16x16). |
| `icono_rombo.png` | 16x16 | - | Rombo dorado (vinetas, mismo que el HUD actual). |
| `icono_aviso_rubi.png` | 16x16 | - | Peligro / error (16x16). |
| `casilla_vacia.png` | 16x16 | - | Casilla sin marcar. |
| `casilla_marcada.png` | 16x16 | - | Casilla marcada (dorada). |
| `radio_vacio.png` | 16x16 | - | Radio sin marcar. |
| `radio_marcado.png` | 16x16 | - | Radio marcado (dorado). |
| `flecha_continuar.png` | 16x16 | - | Triangulo dorado para 'continuar' al final del dialogo: animar subiendo/bajando 2 px con un Tween. |
| `flecha_continuar_grande.png` | 16x16 | - | Variante mas grande de la flecha de continuar. |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).

`flecha_continuar`: colocarla en la esquina inferior derecha de la caja de dialogo y animar su `position:y` +-2 px (x1) con un Tween en bucle.
Los iconos corazon, estrella, engranaje, moneda, gema, inventario y diario son originales dibujados por codigo (sin licencia externa).
