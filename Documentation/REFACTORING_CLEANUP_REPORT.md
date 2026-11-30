# Informe de Refactorización y Limpieza — ECLIPSE: El Último Umbral

## 1. Copia de Seguridad Previa

Antes de ejecutar borrados destructivos (FASE 2), se creó una copia de seguridad externa completa fuera del proyecto activo en:
- `backups/ECLIPSE_Backup_20261130\` (`1,877` archivos, `277.55 MB` iniciales; posteriormente ampliada con `saves_final_pre_reset\` en FASE 10).

## 2. Scripts Nuevos y Refactorizados

| Archivo | Acción | Cambio Técnico Principal |
|---|---|---|
| `scripts/ui/components/responsive_layout.gd` | **Creado** | Sistema responsive centralizado (`Breakpoint`, `apply_screen_frame`, `fit_modal`, `compute_grid_columns`, `fit_cover_rect`, `fit_dialog`, `bind_resize`). |
| `scripts/maps/level_stage_builder.gd` | **Creado** | Extrae de `level_arena.gd` la generación de `TileSet`, obstáculos móviles/frágiles/compuertas/trampas y props/luces de bioma. |
| `scripts/progression/secret_map_evaluator.gd` | **Creado** | Extrae de `progression_manager.gd` la evaluación pura de desbloqueo secreto `secret_1..secret_5`. |
| `scripts/combat/combat_3d_catalog.gd` | **Creado** | Registro centralizado de personajes, armas, jefes, utilidades óseas (`handslot_r`/`handslot_l`), ocultar mallas embebidas (`hide_builtin_gear`) y sombreado de aura (`apply_rim_tint`). |
| `scripts/combat/combat_3d_stage.gd` | **Reescrito** | Escenario 3D GPU con caché bajo demanda (`_packed_cache`), adaptación de encuadre/banner con `ResponsiveLayout`, iluminación Dark Fantasy calibrada y props CC0. |
| `scripts/maps/level_arena.gd` | **Refactorizado (`880 -> 744` líneas)** | Delega construcción a `LevelStageBuilder`, actualiza cobertura parallax ante resize (`_update_parallax_viewport_coverage`) y activa `player.play_victory_pose()` al ganar. |
| `scripts/autoload/progression_manager.gd` | **Refactorizado** | Preload directo de `SecretMapEvaluator` y delegación limpia de `check_secret_map_unlocks()`. |
| `scripts/autoload/save_manager.gd` | **Refactorizado (`513 -> 360` líneas)** | Eliminadas constantes y funciones legacy/autoinfladas: `LEGACY_APP_DIR_NAMES`, `_migrate_previous_userdata_folder()`, `_hash_password()`, `register_profile()`, `authenticate_local()`, `reset_save_for_new_game()`, `_get_legacy_export_path()`, `has_legacy_java_export()`, `_try_import_legacy_java_save()`, `import_legacy_java_save_force()` y `import_legacy_dict()`. |
| `scripts/autoload/game_manager.gd` | **Refactorizado** | Eliminadas funciones redundantes `push_nav_context()` y `logout()`; limpieza de notificaciones (`NotificationManager.clear_all()`) en `return_to_menu()`. |
| `scripts/game/game_hud.gd`, `inventory_screen.gd`, `settings_screen.gd`, `skill_tree.gd` | **Refactorizados** | Eliminados botones duplicados (`BtnResumeGame`, `_btn_resume_game`, señal `resume_game_requested`); flujo único `PAUSA` al abrirse desde Pausa; ocultamiento de `chapter_intro` al pausar; wrap y columnas dinámicas sin scroll horizontal en `InventoryScreen` 4:3. |
| `scripts/ui/components/ui_animator.gd` | **Corregido** | Guarda `has_non_origin_anchor` para impedir deriva posicional en controles anclados durante tweens. |
| `tests/test_suite.gd` y `tests/test_gameplay_runtime.gd` | **Actualizados** | Validación de ausencia de métodos legacy Java en `SaveManager` y guarda determinista cuando un crítico derrota al enemigo de prueba cuerpo a cuerpo. |

## 3. Plugins (Addons) Auditados y Eliminados

Tras verificar `0` referencias en `project.godot`, `scripts/`, `scenes/`, `data/`, `resources/` y `tests/`:

| Carpeta Eliminada | Archivos / Tamaño | Motivo y Sustitución |
|---|---:|---|
| `addons/dialogue_manager/` | `190` archivos (`709.5 KB`) | Sin uso en escenas ni scripts; el juego utiliza `CutscenePlayer` propio con `data/dialogues/*.json`. |
| `addons/phantom_camera/` | `205` archivos (`1,528.1 KB`) | Sin uso; el juego utiliza `Camera2D` con sacudida y límites nativos más `Camera3D` en `Combat3DStage`. |

## 4. Modelos 3D Procedurales Antiguos Eliminados (Sustituidos en FASE 5)

| Ruta Eliminada | Archivos (incl. sidecars `.import/.uid`) | Sustitución |
|---|---:|---|
| `assets/models3d/hero_3d.glb` | `2` (`84.2 KB` base) | Personajes KayKit CC0 Adventurers (`Rogue`, `Rogue_Hooded`, `Knight`, `Barbarian`, `Mage`). |
| `assets/models3d/bosses/` (15 `.glb`) | `30` (`1,411.8 KB`) | Jefes KayKit Adventurers + Skeletons con armas en `BoneAttachment3D`. |
| `assets/models3d/enemies/` (4 `.glb`) | `8` (`199.2 KB`) | Enemigos KayKit Skeletons (`Skeleton_Rogue`, `Minion`, `Mage`, `Warrior`). |
| `assets/models3d/weapons/` (16 `.glb`) | `32` (`189.6 KB`) | 16 armas y escudos CC0 de KayKit Adventurers & Skeletons. |

## 5. Assets, Herramientas y Carpetas Obsoletas Eliminadas

*Nota de auditoría incremental:* Durante FASE 7 el script inicial eliminó paquetes de iconos pensando que no se usaban dinámicamente; la inspección visual y de rutas (`check_missing_resources.py`) detectó `36` archivos sí referenciados por scripts o JSONs y fueron restaurados exactamente desde la copia externa (`assets/ui/gui_pack/icon/` [5], `assets/icons/medieval/` [29], `assets/icons/rpg_props/feathers_01.png` [1] y `assets/images/enemies/enemy_scout.png` [1]), quedando **0 enlaces rotos** en todo el proyecto. El resto quedó permanentemente eliminado:

| Categoría Eliminada | Conteo / Detalle | Verificación |
|---|---|---|
| Herramientas y docs heredadas | `tools/` (`JavaSaveExporter.java`), `MIGRATION_REPORT.md`, `Documentation/License.txt`, `Documentation/Preview.png`, `Documentation/README.txt` | `0` refs; importador Java eliminado de `SaveManager`. |
| Música huérfana | `assets/audio/music/legacy/` (`5` pistas + sidecars), `combat_theme.wav`, `main_theme.wav` | `0` refs (`boot` y `main_menu` usan `cinematic_main_theme.wav`). |
| Sprites y fondos sin uso | `assets/environments/trees/` (`7` PNGs), `assets/tilesets/grounds/` (`7` PNGs), `assets/images/characters/tile_sheets/` (`4` PNGs), `enemy_ship.png`, 4 fondos legacy (`character_preview/select_background.png`, `gameover/victory_background.png`), 4 iconos `assets/images/ui/skill_*.png`, `enemy_sentinel/turret/wraith.png` (conservados `_0`/`_1`), NPCs `001..040` salvo `012` y `016`, `6` edificios sin uso | `0` refs estáticas y dinámicas (`player.gd`, `enemy.gd`, `characters.json`, `level_stage_builder.gd` auditados). |
| Paquetes UI e iconos sobrantes | `assets/ui/gui_pack/bannner/` y `button/` + `49` iconos no usados de `gui_pack/icon/`, subcarpeta `medieval/Food/`, `Tilemaps/` y archivos no referenciados de `Armor/Chests/Materials/Potions/Tools/Weapons`, además de `55` iconos no referenciados de `rpg_props/` | Comprobado con `check_missing_resources.py`: **0 errores de carga**. |
| Carpetas vacías eliminadas | `assets/characters/`, `assets/environments/`, `assets/icons/medieval/Food`, `Tilemaps`, `assets/items/`, `assets/tilesets/`, `addons/` | Directorios sin contenido restante. |

## 6. Verificación Posterior a la Limpieza

- Reimportación Godot `--headless --import --quit`: `0` errores.
- Escáner de rutas `res://` (`check_missing_resources.py`): `0` recursos faltantes reales.
- `tests/test_suite.gd`: **`106 PASSED, 0 FAILED`**.
- `tests/test_gameplay_runtime.gd`: **`51 PASSED, 0 FAILED`**.
- Auditoría multi-resolución GPU + navegación (`phase8_visual_nav_qa.gd`): **`15 PASSED, 0 FAILED`**, **`BOUNDS_WARNS=0`** y **`86` capturas PNG verificadas**.
