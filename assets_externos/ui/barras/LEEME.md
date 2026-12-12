# Barras, sliders y toggles

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).
- `x3/` mismos archivos escalados x3 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x2**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `barra_marco.png` | 96x16 | 8, 4, 8, 4 | Marco vacio de barra (96x16). Usar como texture_under o NinePatch; el hueco interior mide 92x12 (offset 2,2). |
| `barra_relleno_vida.png` | 92x10 | - | Vida del jugador (rubi, como el HUD). 92x10: colocar con offset (2,3) sobre barra_marco (texture_progress_offset). |
| `barra_relleno_mana.png` | 92x10 | - | Energia / mana (teal). 92x10: colocar con offset (2,3) sobre barra_marco (texture_progress_offset). |
| `barra_relleno_jefe.png` | 92x10 | - | Barra de jefe (lavanda). 92x10: colocar con offset (2,3) sobre barra_marco (texture_progress_offset). |
| `barra_relleno_oro.png` | 92x10 | - | Experiencia / eco / progreso (dorado). 92x10: colocar con offset (2,3) sobre barra_marco (texture_progress_offset). |
| `slider_pista.png` | 48x16 | 16, 0, 16, 0 | Pista de slider (48x16, extremos con tope; estira el centro). |
| `slider_tirador.png` | 16x16 | - | Tirador del slider (circulo dorado 16x16). |
| `toggle_apagado.png` | 32x16 | - | Interruptor apagado (32x16). |
| `toggle_encendido.png` | 32x16 | - | Interruptor encendido (32x16). |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).

Barra de vida: `TextureProgressBar` con `texture_under = barra_marco` (96x16, estirable con `nine_patch_stretch` y `stretch_margin_left/right = 8`), `texture_progress = barra_relleno_*` y `texture_progress_offset = (2, 3)` (x1; (4,6) en x2). El relleno ya trae extremos redondeados de 16 px: con `nine_patch_stretch` usar `stretch_margin_left/right = 16`.
