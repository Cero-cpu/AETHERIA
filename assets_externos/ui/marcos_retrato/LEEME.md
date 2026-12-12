# Marcos de retrato

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).
- `x3/` mismos archivos escalados x3 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x2**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `marco_retrato_violeta.png` | 32x32 | 6, 6, 6, 6 | Marco hueco 32x32, tipo 9-slice, para retratos y casillas de objeto. Esquinas con remache. |
| `marco_retrato_dorado.png` | 32x32 | 6, 6, 6, 6 | Marco hueco dorado (personaje activo, objeto raro). |
| `marco_retrato_circular_violeta.png` | 32x32 | - | Anillo circular 32x32 con centro transparente. Dibujar el retrato debajo (recortado en circulo). |
| `marco_retrato_circular_dorado.png` | 32x32 | - | Anillo circular dorado 32x32 con centro transparente. |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).

Los marcos tienen el centro transparente: dibujar primero el retrato (300x300 reescalado) y encima el marco; poner `panel_interior` debajo como fondo.
