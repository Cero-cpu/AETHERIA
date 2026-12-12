# Tema de UI de AETHERIA

`tema_aetheria.tres` usa el pack de `assets_externos/ui` (x2) y Pixelify Sans. Asignarlo al nodo raiz de un menu (`theme = ...`) y poner `texture_filter = Nearest` en ese nodo.

- Panel / PanelContainer: panel de dialogo. Variaciones `PanelDorado`, `PanelHundido`, `PanelInterior`, `PanelTooltip`, `PanelLista`, `PanelCinta` (y `Caja*` para PanelContainer).
- Button (4 estados + foco), variaciones `BotonConfirmar`, `BotonPeligro`, `BotonRedondo` (texturas x3, 96 px).
- ProgressBar, HSlider, CheckBox (casilla/radio), CheckButton (toggle), Label, RichTextLabel.
- Paneles opacos: para transparencia usar `self_modulate.a = 0.92`.

## Cursores (NO activados: juego movil)
Para PC: `Input.set_custom_mouse_cursor(load("res://assets_externos/ui/cursores/x2/cursor_flecha.png"), Input.CURSOR_ARROW, Vector2(2,2))` y `cursor_mano.png` con `Input.CURSOR_POINTING_HAND` y hotspot (6,2) (valores x1; con x2 duplicar: (4,4) y (12,4)).
