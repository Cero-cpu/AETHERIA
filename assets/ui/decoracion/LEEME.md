# Decoracion

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).
- `x3/` mismos archivos escalados x3 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x2**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `separador_ornamental.png` | 96x16 | - | Linea lavanda con rombo dorado central (96x16). Entre secciones de un menu. |
| `rombo_dorado.png` | 16x16 | - | Rombo dorado de adorno (16x16). |
| `rombo_teal.png` | 16x16 | - | Rombo teal de adorno (16x16). |
| `linea_horizontal.png` | 16x16 | 0, 0, 0, 0 | Linea de 16x16 repetible en horizontal. |
| `remache_dorado.png` | 8x8 | - | Remache dorado 8x8 para esquinas de paneles. |
| `remache_violeta.png` | 8x8 | - | Remache violeta 8x8. |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).
