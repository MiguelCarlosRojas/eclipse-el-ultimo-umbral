# Documentación Técnica y de Diseño — ECLIPSE: El Último Umbral

Bienvenido a la documentación oficial de **ECLIPSE: El Último Umbral**, videojuego 2D de acción, aventura RPG, fantasía oscura y terror psicológico desarrollado en **Godot Engine 4.7.2** y **GDScript** por *Eclipse Studio*.

## Índice de Documentos

- [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md) — Concepto, tono, personajes jugables, aliados, antagonista, mundos y pilares jugables.
- [PROJECT_ARCHITECTURE.md](PROJECT_ARCHITECTURE.md) — Estructura real de carpetas, escena raíz, 10 Autoloads, componentes animados y flujo de datos JSON.
- [GAMEPLAY_SYSTEMS.md](GAMEPLAY_SYSTEMS.md) — Física 2D `CharacterBody2D` (`ESPACIO`), combate desarmado, arsenal de 15 mundos, diseño multi-sector y `LevelNavigationValidator`.
- [PROCEDURAL_COMBAT_AND_AI.md](PROCEDURAL_COMBAT_AND_AI.md) — IA táctica por percepciones/biomas, síntesis procedural de ataques bajo demanda (1.44M–1.728M enemigos / 11.0592M jefes), `ProjectilePool` y perfiles de los 15 jefes.
- [STORY_AND_ENDINGS.md](STORY_AND_ENDINGS.md) — Trama, decisiones críticas, notas, mapas secretos ocultos hasta su hallazgo, evaluador y galería confidencial de 4 finales.
- [PROGRESSION_SYSTEM.md](PROGRESSION_SYSTEM.md) — Sistema centralizado `UnlockManager`, `QuestManager`, experiencia, 16 habilidades, 34 objetos/armas y 20 logros.
- [SAVE_SYSTEM.md](SAVE_SYSTEM.md) — Guardado atómico v4 por ranuras, respaldo `.bak`, puntos de control y compatibilidad de migración heredada.
- [UI_GUIDELINES.md](UI_GUIDELINES.md) — Sistema animado (`UIAnimator`, `Animated*`), menú atmosférico sin personajes, HUD distribuido en 5 zonas y accesibilidad `reduce_motion`.
- [ASSET_INVENTORY.md](ASSET_INVENTORY.md) — Inventario auditado de recursos activos en `assets/`.
- [ASSET_INTEGRATION_MAP.md](ASSET_INTEGRATION_MAP.md) — Mapa verificado de referencias `res://` hacia escenas, scripts y JSON.
- [TEST_REPORT.md](TEST_REPORT.md) — Resultados de pruebas automatizadas headless, runtime y exportación.
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) — Hitos completados y mejoras futuras recomendadas.
