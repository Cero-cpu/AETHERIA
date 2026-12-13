# Botones con estados

PNG recoloreados a la paleta de AETHERIA (indigo #140c29, violeta #8c47d9, lavanda #a48cf0, dorado #f5cc61, teal #4de0cc, rubi #db4280).
Pack base: Kenney (CC0), ver `../LICENCIAS.md`. Adaptacion con `/home/cachy/aetheria_descargas_ui/scripts/construir_ui.py`.

- `./` tamano original (pixel nativo del pack).
- `x2/` mismos archivos escalados x2 (nearest).
- `x3/` mismos archivos escalados x3 (nearest).

Escala recomendada con el viewport 1152x648 (stretch canvas_items): **x2**.
Importar con `texture_filter = Nearest` (el proyecto no define filtro por defecto; en el nodo: Canvas Item > Texture > Filter = Nearest).

| Archivo | Tamano (x1) | Margenes 9-slice x1 (izq, arr, der, abajo) | Uso |
|---|---|---|---|
| `boton_normal.png` | 48x48 | 6, 6, 6, 8 | Reposo. |
| `boton_hover.png` | 48x48 | 6, 6, 6, 8 | Cursor encima / foco (borde dorado). |
| `boton_pulsado.png` | 48x48 | 6, 6, 6, 6 | Pulsado (sin sombra: desplaza el texto 1-2 px hacia abajo). |
| `boton_deshabilitado.png` | 48x48 | 6, 6, 6, 8 | Accion no disponible. |
| `boton_confirmar.png` | 48x48 | 6, 6, 6, 8 | Aceptar / continuar (borde teal). |
| `boton_peligro.png` | 48x48 | 6, 6, 6, 8 | Borrar / salir sin guardar (borde rubi). |
| `boton_redondo_normal.png` | 32x32 | - | Boton circular de accion (USAR, saltar). Aro dorado. |
| `boton_redondo_hover.png` | 32x32 | - | Boton circular con foco. |
| `boton_redondo_pulsado.png` | 32x32 | - | Boton circular pulsado. |
| `boton_redondo_deshabilitado.png` | 32x32 | - | Boton circular no disponible. |
| `boton_cerrar.png` | 16x16 | - | Boton X de cerrar ventana (16x16). |
| `boton_cerrar_hover.png` | 16x16 | - | Cerrar con foco. |

Margenes en `x2/` = doble, en `x3/` = triple. En Godot: `NinePatchRect` con `patch_margin_*` (o `StyleBoxTexture` con `texture_margin_*`).
