# VELMORPH

Metroidvania 2D en pixel art, hecho con Godot 4.7 (perfil Mobile) y GDScript; se publica en Android.
El juego se llama **VELMORPH**. "AETHERIA" es solo el nombre viejo de la carpeta y del repo
(Cero-cpu/AETHERIA, rama `main`). La protagonista es Vespera.

## Reglas del proyecto
- El usuario edita escenas a mano en el editor: nunca regenerar ni sobrescribir `.tscn` con los
  generadores de `herramientas/`; revisar `git diff` antes de tocar una escena.
- Los guardados viven en el user dir "AETHERIA" (`config/custom_user_dir_name`): no cambiarlo, ni
  `const JUEGO` en `sistemas/partida/partida.gd`.
- Arte de terceros solo con licencia CC0 (o la que el usuario apruebe), anotada en un
  `LICENCIA.txt` junto al archivo. Nada de recrear arte de juegos existentes.
- Paleta de la UI: el menú principal (y sus páginas) es carmesí monocromo, según ~/Descargas/referencia_loby;
  el resto de la UI sigue en azules del abismo. El violeta queda solo para Vespera.
- No cerrar procesos de Godot por patrón: solo los PID propios (el editor del usuario suele estar abierto).

## Comprobar cambios
- Importar recursos/clases nuevas: `godot --headless --path . --import`
- Pruebas: `godot --headless --path . res://capitulos/cap1/pruebas/prueba_guardado.tscn`
  (también `prueba_mapa`, `prueba_backtracking`, `prueba_enemigos`; jefe: `capitulos/cap1/jefe/prueba_jefe.tscn`
  con `PRUEBA=auto`). Buscar `RESULTADO: OK` / `FIN ...: OK`.
- Capturas con ventana: `godot --path . res://capitulos/cap1/pruebas/captura_menu.tscn --resolution 1600x720 -- <modo> salida.png`
  (modos: `menu`, `menu_partida`, `confirmar`, `pagina:audio|video|juego|controles|extras`); mapa: `captura_mapa.tscn`.
- Lint de GDScript: `gdlint <archivos.gd>` (configuración en `gdlintrc`, líneas de hasta 140).
  `gdformat --check` solo informa; no reformatear archivos enteros sin pedirlo.
- APK de prueba: `godot --headless --path . --export-debug "Android" builds/VELMORPH-prueba.apk` (`builds/` no se sube).

## GodotPrompter
Antes de construir un sistema de Godot nuevo (no para cambios dentro de uno que ya existe), busca la
skill `godot-prompter:*` que corresponda y síguela, por ejemplo: `player-controller`, `state-machine`,
`camera-system`, `hud-system`, `godot-ui`, `responsive-ui`, `save-load`, `particles-vfx`, `shader-basics`,
`tween-animation`, `animation-system`, `audio-system`, `mobile-development`, `export-pipeline`,
`godot-debugging`, `godot-optimization`. Para revisar código: `godot-code-review`.
Agentes especialistas: `godot-prompter:godot-game-architect` (diseño), `godot-game-dev` (implementar),
`godot-ui-designer`, `godot-animator`, `godot-shader-author`, `godot-performance-profiler`, `godot-code-reviewer`.
