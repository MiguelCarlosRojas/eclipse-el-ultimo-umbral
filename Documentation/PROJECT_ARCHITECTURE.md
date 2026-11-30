# Arquitectura del Proyecto — ECLIPSE: El Último Umbral

## 1. Información Técnica General

- **Título oficial:** ECLIPSE: El Último Umbral
- **Motor:** Godot Engine 4.7.2 (`GL Compatibility`, `1280x720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`)
- **Lenguaje:** GDScript modular (`60` scripts en `scripts/`, `17` escenas en `scenes/`)
- **Identidad y persistencia:** Cero pantallas de login, cero importadores legacy Java/.dat y arranque directo en `scenes/boot/boot.tscn` -> `scenes/ui/menu/main_menu.tscn`.

## 2. Autoloads y Registros Principales (`project.godot`)

| Orden | Autoload | Script Real | Responsabilidad |
|---:|---|---|---|
| 1 | `AudioManager` | `scripts/autoload/audio_manager.gd` | Buses (`Master`, `Music`, `SFX`, `Ambient`, `Notifications`), música adaptativa y efectos 2D/3D |
| 2 | `InputManager` | `scripts/autoload/input_manager.gd` | Mapeo de `InputMap` (`ESPACIO` salto, `[V]` pesado, `[Shift]` esquiva), detección de conflictos |
| 3 | `NotificationManager` | `scripts/autoload/notification_manager.gd` | Cola priorizada de notificaciones *toast* con `clear_all()` al regresar al menú |
| 4 | `UnlockManager` | `scripts/autoload/unlock_manager.gd` | Desbloqueo progresivo (`inventory`, `weapons`, `skills`, `achievements`, `endings_gallery`, `maps`) |
| 5 | `QuestManager` | `scripts/progression/quest_manager.gd` | 5 misiones principales (`data/quests/quests.json`) |
| 6 | `ProgressionManager` | `scripts/autoload/progression_manager.gd` | 15 mapas, 225 niveles, 15 jefes, XP/nivel, inventario, 120 talentos en 10 ramas y 20 logros; delega secretos a `SecretMapEvaluator` |
| 7 | `NarrativeManager` | `scripts/autoload/narrative_manager.gd` | Aliados, 4 decisiones narrativas, notas, salas secretas y evaluación de los 4 finales |
| 8 | `SaveManager` | `scripts/autoload/save_manager.gd` | Guardado JSON `v4` en ranuras locales `user://saves/` (`slot_1..3`), respaldos `.bak`, escritura atómica `.tmp` y ajustes `settings.cfg` |
| 9 | `GameManager` | `scripts/autoload/game_manager.gd` | Transiciones animadas, contexto de retorno (`return_to_previous_or_menu`), checkpoints y cinemáticas |
| 10 | `WeaponManager` | `scripts/autoload/weapon_manager.gd` | Catálogo modular de armas (`unarmed` + 16 armas cubriendo 15 mundos) |

## 3. Subsistemas Refactorizados y Especializados

- **Diseño Responsive (`ResponsiveLayout` — `scripts/ui/components/responsive_layout.gd`):** Breakpoints (`COMPACT`, `STANDARD`, `ULTRAWIDE`), márgenes adaptativos, ajuste de modales (`fit_modal`), grillas dinámicas (`compute_grid_columns`), cobertura de fondos (`fit_cover_rect`), diálogos (`fit_dialog`) y callback dinámico de redimensionamiento (`bind_resize`).
- **Construcción de Escenarios (`LevelStageBuilder` — `scripts/maps/level_stage_builder.gd`):** Extraído de `level_arena.gd`; genera `TileSet`, acentos cromáticos de bioma, plataformas móviles/frágiles, compuertas con interruptor, trampas y decoración escénica.
- **Evaluación de Mundos Secretos (`SecretMapEvaluator` — `scripts/progression/secret_map_evaluator.gd`):** Extraído de `progression_manager.gd`; evalúa condiciones de descubrimiento de `secret_1..secret_5`.
- **Combate 3D Híbrido (`Combat3DCatalog` + `Combat3DStage` — `scripts/combat/`):** Carga bajo demanda con caché `_packed_cache`, acoplamiento óseo `handslot_r`/`handslot_l` (`BoneAttachment3D`), ocultar armas embebidas (`hide_builtin_gear`), escenografía gótica CC0, choques cercanos y transformaciones Fase 2+ de los 15 jefes.
- **Combate Procedural e IA:** `ProceduralAttackEngine`, `EnemyAIController`, `BossCombatProfiles`, `ProjectilePool`.

## 4. Estructura Definitiva de Carpetas

```text
krunker/
├── project.godot
├── export_presets.cfg
├── assets/
│   ├── audio/            # Música activa (13 pistas) y efectos de sonido
│   ├── buildings/        # Edificios de bioma referenciados
│   ├── fonts/            # Fuentes tipográficas del proyecto
│   ├── icons/            # Iconos UI medieval (solo subconjunto referenciado) y rpg_props activos
│   ├── images/           # Protagonista (unarmed/armado), enemigos, jefes, 15 fondos de bioma, tilesets y UI
│   ├── models3d/
│   │   └── store_cc0/    # Única carpeta 3D activa: characters/, weapons/, stage/, licenses/ (88 archivos)
│   └── shaders/          # Shaders 2D/UI activos
├── data/                 # JSON: achievements, bosses, characters, dialogues, items, levels, maps, quests, skills, styles, weapons
├── resources/            # Tema `dark_fantasy_theme.tres` y `default_bus_layout.tres`
├── scenes/               # 17 escenas `.tscn` (`boot/`, `game/`, `maps/`, `ui/`)
├── scripts/              # 60 scripts `.gd` organizados por dominio (`ai`, `autoload`, `bosses`, `combat`, `data`, `enemies`, `game`, `maps`, `player`, `progression`, `ui`)
├── tests/                # Suites automatizadas (`test_suite.gd`, `test_gameplay_runtime.gd`)
├── Documentation/        # Informes técnicos y de verificación
└── exports/windows/      # Ejecutable final `EclipseElUltimoUmbral.exe` (140.13 MB)
```
