# Paneles y cajas (9-slice)

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).
- `x3/` mismos archivos escalados x3 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x2 (bordes de 2 px, igual que el HUD actual)**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `panel_dialogo.png` | 48x48 | 6, 6, 6, 8 | Caja de dialogo, menus, paneles de HUD. Fondo indigo del HUD, borde violeta, remaches. |
| `panel_dorado.png` | 48x48 | 6, 6, 6, 8 | Panel destacado (objetivo, jefe, recompensa, placa de nombre). |
| `panel_hundido.png` | 48x48 | 6, 6, 6, 6 | Panel sin sombra, mas oscuro: hueco de inventario, fondo de lista. |
| `panel_interior.png` | 44x44 | 3, 3, 3, 3 | Relleno liso oscuro para ranuras, campos de texto o fondo tras un retrato. |
| `panel_tooltip.png` | 48x48 | 4, 4, 4, 4 | Tooltips, descripciones de objetos, avisos teal. |
| `panel_lista.png` | 48x48 | 4, 4, 4, 4 | Fondo de listas (misiones, opciones) con separadores internos. |
| `cinta_titulo.png` | 96x32 | 32, 0, 32, 0 | Cinta violeta con filo dorado para titulos (MENU, PAUSA, nombre de capitulo). 96x32; estira solo el centro. |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).

Los paneles son opacos. El HUD actual usa alfa 0.92: aplicar `modulate = Color(1,1,1,0.92)` si se quiere la misma transparencia.
`cinta_titulo` solo estira el centro (margen izq/der 32 en x1); la altura no se estira.
