# Estructura de AETHERIA

- `assets/` — arte y audio externo (audio, fuentes, ui, cap1, logo). Con sus LICENCIAS.
- `sistemas/` — autoloads y sistemas reutilizables (audio, hud, mundo, partida, mapa, pausa, juice, diálogo…).
- `personajes/` — `base/` (personaje base y componentes), `npc_base/`, `reinos/<reino>/` (lumenar, pyrothar, sylvaneth).
- `niveles/base/` — niveles y tilesets base.
- `ui/inicio_juego/` — menú principal, carga y entrada al juego.
- `capitulos/cap1/` — capítulo 1: escenas, jefe, enemigos, npcs, arte, pruebas, planes.

Regla: mover carpetas solo con el editor de Godot cerrado y reimportar (`godot --headless --import`).
