# Beatline

Runner rítmico 3D por carriles para móvil. Avanzas solo por una pista neón de 5 carriles: desliza para cambiar de carril y toca para saltar; los obstáculos llegan al ritmo de la música. Hay **niveles estándar** de dificultad creciente (cada uno con su música, su estética y sus mecánicas: acelerones, curvas, saltos largos, jefe) y **un nivel diario** igual para todo el mundo, generado desde la fecha (se pueden jugar el de hoy y el de ayer). Sin música con derechos de autor.

> Estado: prototipo jugable con 6 niveles estándar (4–6 hardcore, con jefes), progresión local (gemas, misiones diarias, racha, armario). Ver [docs/ROADMAP.md](docs/ROADMAP.md).

## Requisitos
- **Godot 4.7.2-stable** (estándar, no .NET): https://github.com/godotengine/godot/releases/tag/4.7.2-stable
- Git y Git LFS (`git lfs install`).
- Para los scripts de `tools/`: una shell bash (en Windows sirve Git Bash).

## Abrir y jugar
1. Abre Godot 4.7.2 → **Importar** → selecciona `project.godot` de esta carpeta.
2. Pulsa **F5** (o el botón ▶).

Controles en PC: **← →** o **A/D** cambian de carril, **Espacio / ↑ / W** salta, **F3** muestra/oculta el overlay de depuración. Con el ratón: arrastrar horizontal = carril, clic corto o arrastrar hacia arriba = salto. Tras morir, toca o pulsa Espacio para reintentar.

Forzar una semilla o fecha (depuración), desde la terminal:
```bash
godot --path . -- --seed=12345
godot --path . -- --date=2026-12-31
godot --path . -- --stage=2 --invencible   # arranca el nivel estándar 2 sin poder morir
```

## Verificar (headless)
```bash
./tools/verify.sh                          # importa, corre tests y un smoke test de la escena
./tools/godot.sh -s res://tests/run_tests.gd   # solo tests
```
`tools/godot.sh` busca Godot en la variable `GODOT`, luego `godot`/`godot4` en el PATH y luego `~/Tools/godot/Godot_v4.7.2-stable_win64_console.exe`.

## Estructura
```
project.godot
scenes/          main.tscn, game.tscn, ui/hud.tscn
scripts/
  core/          game_manager, daily_seed, rhythm_clock, settings_store, main
  config/        clases Resource de configuración
  level/         level_pattern, level_catalog, speed_profile, lane_track, obstacle_spawner, obstacle
  player/        player_controller, input_handler
  audio/         music_generator, track_library, track_player, sfx_player, synth_voices
  fx/            neon_fx, level_theme, boss, camera_rig, neon_palette
  ui/            hud, main_menu, neon_theme, retro_window, retro_gif, segment_display, debug_overlay
resources/       configuración .tres (juego, música, dificultad)
assets/          audio/, fonts/, shaders/
tests/           runner propio + test_*.gd
tools/           godot.sh, verify.sh, music/compose.py, art/generate_art.gd
docs/            DECISIONES.md, ROADMAP.md
```

Guía para trabajar con Claude Code: [CLAUDE.md](CLAUDE.md).
