# Dependencias del Proyecto — ECLIPSE: El Último Umbral

## 1. Motor y Entorno de Ejecución

- **Godot Engine:** `v4.7.2.stable.official` (`GL Compatibility`, física Jolt/2D nativa)
- **Plataforma destino verificada:** Windows Desktop (`exports/windows/EclipseElUltimoUmbral.exe`)
- **Plugins activos (`addons/`):** **Ninguno** (`0` complementos). Se verificaron `0` dependencias y se eliminaron completamente `addons/dialogue_manager` (`190` archivos) y `addons/phantom_camera` (`205` archivos).

## 2. Grafo de Dependencias Internas

### 2.1 Autoloads Globales (`project.godot`)

- `AudioManager` <- configuración `resources/default_bus_layout.tres` y pistas en `assets/audio/`
- `InputManager` <- acciones del proyecto (`move_left`, `move_right`, `jump`, `attack`, `heavy_attack`, `dodge`, `special_ability`, `pause`, `open_inventory`, `open_skills`, `open_map`)
- `NotificationManager` <- consumido por UI, `ProgressionManager`, `UnlockManager`, `LevelArena`
- `UnlockManager` <- dependiente de `ProgressionManager` y `NarrativeManager`
- `QuestManager` <- `data/quests/quests.json` y `ProgressionManager`
- `ProgressionManager` <- `data/maps/`, `data/levels/`, `data/bosses/`, `data/items/`, `data/skills/`, `data/achievements/`, `CombatStyleRegistry`, `SecretMapEvaluator`
- `NarrativeManager` <- `data/characters/`, `data/dialogues/`, `data/endings/`
- `SaveManager` <- `ProgressionManager`, `NarrativeManager`, `UnlockManager`, `QuestManager`, `AudioManager`, `InputManager`, `CombatStyleRegistry`
- `GameManager` <- escenas `scenes/ui/*`, `scenes/maps/main/level_arena.tscn`, `SaveManager`, `NotificationManager`
- `WeaponManager` <- `data/weapons/weapons.json`, `WeaponData`, `AttackData`

### 2.2 Escenas y Controladores Clave

| Escena (`.tscn`) | Script Principal | Dependencias Críticas |
|---|---|---|
| `scenes/boot/boot.tscn` | `scripts/ui/boot.gd` | `ResponsiveLayout`, `GameManager`, `AudioManager`, `logo.png` |
| `scenes/ui/menu/main_menu.tscn` | `scripts/ui/main_menu.gd` | `ResponsiveLayout`, `SaveManager`, `UnlockManager`, `StyleSelectionModal`, `bg_eclipse_menu.png` |
| `scenes/ui/maps/map_selection.tscn` | `scripts/ui/map_selection.gd` | `ResponsiveLayout`, `ProgressionManager`, `GameManager` |
| `scenes/ui/inventory/inventory_screen.tscn` | `scripts/ui/inventory_screen.gd` | `ResponsiveLayout`, `ProgressionManager`, `WeaponManager`, `ItemInspectModal` |
| `scenes/ui/skills/skill_tree.tscn` | `scripts/ui/skill_tree.gd` | `ResponsiveLayout`, `ProgressionManager`, `120` nodos en `skills.json` |
| `scenes/ui/achievements/achievements_screen.tscn` | `scripts/ui/achievements_screen.gd` | `ResponsiveLayout`, `ProgressionManager` |
| `scenes/ui/endings/endings_gallery.tscn` | `scripts/ui/endings_gallery.gd` | `ResponsiveLayout`, `NarrativeManager`, `GameManager` |
| `scenes/ui/settings/settings_screen.tscn` | `scripts/ui/settings_screen.gd` | `ResponsiveLayout`, `SaveManager`, `InputManager`, `AudioManager` |
| `scenes/ui/cutscene/cutscene_player.tscn` | `scripts/ui/cutscene_player.gd` | `ResponsiveLayout`, `NarrativeManager`, `GameManager` |
| `scenes/ui/notifications/notification_layer.tscn` | `scripts/ui/notification_layer.gd` | `ResponsiveLayout`, `NotificationManager` |
| `scenes/maps/main/level_arena.tscn` | `scripts/maps/level_arena.gd` | `LevelStageBuilder`, `LevelNavigationValidator`, `LevelPacingPlanner`, `ProjectilePool`, `Combat3DStage`, `Player`, `GameHUD` |
| `scenes/game/hud/game_hud.tscn` | `scripts/game/game_hud.gd` | `ResponsiveLayout`, `UnlockManager`, `WeaponManager`, `InputManager` |
| `scenes/game/player/player.tscn` | `scripts/player/player.gd` | `PlayerCombatController`, `WeaponManager`, `MeleeSlashFX`, sprites `protagonist/` |
| `scenes/game/enemies/enemy.tscn` | `scripts/enemies/enemy.gd` | `EnemyAIController`, `ProceduralAttackEngine`, sprites `enemies/` |
| `scenes/game/bosses/boss.tscn` | `scripts/bosses/boss.gd` | `BossCombatProfiles`, `ProceduralAttackEngine`, `Combat3DStage` |

## 3. Activos Externos Empaquetados (CC0)

- `assets/models3d/store_cc0/` (`88` archivos fuente + licencias CC0): modelos KayKit (`Adventurers`, `Skeletons`, `Dungeon Remastered`, `Halloween Bits`) y biblioteca estándar Quaternius (`AnimationLibrary_Godot_Standard.glb`). Ver detalle completo en `Documentation/THIRD_PARTY_3D_ASSETS.md`.

## 4. Integridad y Tamaño Final

- Auditoría automatizada de referencias (`check_missing_resources.py`): **`0` rutas rotas reales** en `scripts/`, `scenes/`, `data/`, `resources/` y `project.godot`.
- Tamaño del proyecto limpio (excl. `.godot/` y `exports/`): **`808` archivos (`95.32 MB`)** — `60` scripts `.gd` y `17` escenas `.tscn`.
