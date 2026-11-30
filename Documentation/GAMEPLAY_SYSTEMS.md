# Sistemas de Jugabilidad Híbrida 2D/3D — ECLIPSE: El Último Umbral

## 1. Movimiento, Física y Esquiva (`scripts/player/player.gd`)

- `CharacterBody2D` con `GRAVITY = 1180`, `BASE_SPEED = 270`, `BASE_JUMP = -575`, *coyote time* (`0.13 s`), *jump buffer* (`0.12 s`), salto variable y fricción deslizante en hielo (`ice_slippery` en `map_8`).
- Salto asignado por defecto a **`KEY_SPACE` (`ESPACIO`)**, con guardia anti-salto al reanudar desde Pausa (`_pause_guard_timer`), y doble salto mediante `exp_3`.
- **10 Estilos de Combate diferenciados (`CombatStyleRegistry`, `data/styles/combat_styles.json`):** *Duelista de Acero*, *Guardián del Umbral*, *Berserker Carmesí*, *Cazador de Sombras*, *Arcanista Rúnico*, *Explorador Errante*, *Monje del Vacío*, *Centinela Táctico*, *Danzante de Cuchillas* y *Vigía del Abismo* (sin prefijos de apodos anteriores). Cada estilo modifica vida, daño, defensa, velocidad, tasa crítica, cadencia de combos, enfriamiento de esquiva/especial, robo de vida, furia a baja vida, salto, daño contra jefes y compatibilidad de armas sin otorgar armas gratuitas.

## 2. Combate Híbrido 2D + 3D Cuerpo a Cuerpo (`Combat3DStage`)

- **Activación estrictamente condicional (`scripts/combat/player_combat_controller.gd`, `scripts/combat/combat_3d_stage.gd`):** El duelo 3D en `SubViewport` transparente (`own_world_3d = true`, `Camera3D`, `DirectionalLight3D`, `OmniLight3D`, `GPUParticles3D` y podio rúnico) se dispara **únicamente** cuando un golpe cuerpo a cuerpo real impacta (`hits > 0`) a un enemigo o jefe dentro del alcance de melee. Nunca se activa al aire ni con disparos a distancia.
- **Modelos 3D riggeados reales (`assets/models3d/`):** El héroe (`hero_3d.glb`, `Skeleton3D` de 16 huesos + `AnimationPlayer`) acopla dinámicamente en `BoneAttachment3D("Hand_R")` el `.glb` exacto del arma equipada (o combate desarmado sin malla de arma), ejecutando `punch_combo`, `kick_spin`, `heavy_slam`, `air_strike`, `weapon_slash_light/heavy`, `weapon_spear_thrust`, `weapon_whip_lash`, `dodge_roll` y `finisher` frente al arquetipo enemigo/jefe correspondiente (`hit_recoil` / `fall`), aplicando el daño **una sola vez** desde la lógica autoritativa 2D y retornando al plano 2D automáticamente.

## 3. Escenarios Expansivos (9–12 Sectores, Obstáculos y Fondos Limpios)

- **Fondo único sin capas basura (`level_arena.tscn`, `level_arena.gd`):** Se eliminaron hojas sueltas de árboles y edificios secundarios heredados; cada bioma usa exclusivamente su textura atmosférica dedicada con espejo horizontal continuo en `Parallax2D` (`BgTextureMirror`, `repeat_size = 3840`, `z_index = -100`).
- **Mundos amplios y multinivel (`LevelNavigationValidator`, `LevelPacingPlanner`, `LevelObstacles`):**
  - Niveles principales de **`204` a `240` tiles (`13,056`–`15,360 px`)** en **`9` a `12` sectores** temáticos; mundos secretos de **`176` tiles (`11,264 px`)** en `9` sectores; arenas de jefe de `44` tiles; altura de **`16` tiles (`1,024 px`)** incluyendo criptas/pozos subterráneos (`y=11..15`) y torres elevadas (`y=2..9`).
  - Obstáculos interactivos reales en `scripts/maps/level_obstacles.gd`: `MovingPlatform` horizontal/vertical, `FragilePlatform` rompible temporal, `MechanismSwitch` + `LockedGate`, y `BiomeTrapHazard` (`spikes`, `laser_pulse`, `poison_vent`, `frost_geyser`, `falling_debris`).
  - Telemetría desglosada en `get_pacing_telemetry()` para exploración, combate, obstáculos, plataformas, misiones laterales y jefes.

## 4. Transformaciones 3D de Jefes (Fase 2+)

- Al alcanzar la Fase 2, cualquiera de los **15 jefes** (`boss_1..boss_10` incluido Vane y `secret_boss_1..secret_boss_5`) pausa brevemente su simulación (`set_cinematic_hold`) mientras `Combat3DStage` reproduce la cinemática de transformación 3D exclusiva con órbita de cámara (`transform_p2`), expansión de alas/cuerpo/armamento, partículas 3D e iluminación por jefe.
- Tras la cinemática, el combate de Fase 2+ continúa sincronizando en vivo la forma 3D transformada del jefe (`idle_p2`, `boss_slam_3d`, `boss_beam_3d`, `boss_charge_3d`, `boss_nova_3d`) sobre su posición autoritativa en arena.
