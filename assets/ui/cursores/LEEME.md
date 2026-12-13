# Cursores

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x2**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `cursor_flecha.png` | 18x18 | - | Cursor normal (hotspot arriba-izquierda, ~ (1,1)). |
| `cursor_mano.png` | 18x18 | - | Cursor sobre elemento interactivo. |
| `cursor_mano_dorada.png` | 18x18 | - | Cursor de mano dorada (accion especial). |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).

Hotspot aproximado: flecha (2,2), mano (6,2) en x1. Usar `Input.set_custom_mouse_cursor(textura, Input.CURSOR_ARROW, hotspot)` con la version x2.
