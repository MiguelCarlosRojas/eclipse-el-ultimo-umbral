# Informe de Pruebas y Verificación — ECLIPSE: El Último Umbral

## 1. Suite Automatizada Principal (`tests/test_suite.gd`)

- **Comando:** `Godot_v4.7.2-stable_win64_console.exe --headless --path ... --script res://tests/test_suite.gd`
- **Resultado final (tras limpieza y refactorización completa):** **`106 PASSED, 0 FAILED`** (*Nota:* pasó de 109 a 106 aserciones al sustituir las 4 pruebas de importación legacy Java por la comprobación explícita de eliminación de `import_legacy_*` en `SaveManager`).
- **Cobertura principal:**
  - Carga de los 10 Autoloads (`AudioManager`, `InputManager`, `NotificationManager`, `UnlockManager`, `QuestManager`, `ProgressionManager`, `NarrativeManager`, `SaveManager`, `GameManager`, `WeaponManager`).
  - Registros íntegros: **15 mapas** (10 principales + 5 secretos), **225 niveles**, **15 jefes**, **34 objetos**, **17 perfiles de armas**, **10 estilos de combate**, **120 talentos en 10 ramas**, **20 logros**, **5 misiones**, **4 decisiones** y **4 finales**.
  - Transitabilidad verificada en **225/225 niveles** (`LevelNavigationValidator`, `0` fallos).
  - Combate procedural: `min = 78,382,080` configuraciones por arquetipo enemigo (`250` muestras únicas generadas en `84.99 ms`) y `min = 11,059,200` por cada uno de los 15 jefes (`500` muestras Vane 4 fases en `28.81 ms`).
  - Instanciación limpia de las **17 escenas `.tscn`**, reglas de secretos ocultos `secret_1..secret_5`, guardado atómico `v4` y ausencia de autorescate legacy Java.

## 2. Suite Runtime de Gameplay, HUD y Jefe Final (`tests/test_gameplay_runtime.gd`)

- **Comando:** `Godot_v4.7.2-stable_win64_console.exe --headless --path ... --script res://tests/test_gameplay_runtime.gd`
- **Resultado final:** **`51 PASSED, 0 FAILED`**
- **Validaciones destacadas:**
  - Menú Principal sin cartas de personajes ni botones `.dat`; `CONTINUAR` oculto sin guardado y visible con `DiaryDock` cuando existe partida.
  - Desarmado real sin armas visibles, obtención/equipamiento con compatibilidad por estilo (`shadow_hunter` + `weapon_oak_bow` bloqueando `weapon_eclipse_reaver`), e inspección modal `ItemInspectModal`.
  - Física y controles: `S` nunca salta, `ESPACIO` salta (`-586 px/s`) y ejecuta doble salto; guarda de pausa impide salto accidental tras despausar.
  - Choque cuerpo a cuerpo activa `Combat3DStage` tras impacto real y proyectiles con `ProjectilePool`.
  - Checkpoints exactos (`player_x = 920`, `hp = 75`, omisión `10 -> 9` enemigos).
  - Vane (`boss_10`) Fase 4 (`chronos_warp`): benchmark de 120 ticks de física = **`1,869.56 ms`** (**`15.580 ms/tick`** promedio, `pool_peak = 0/140`).

## 3. Auditoría GPU Multi-Resolución, Pausa y Navegación (`phase8_visual_nav_qa.gd`)

- **Modo de ejecución:** Godot 4.7.2 en ventana gráfica real **OpenGL 3.3 Compatibility** (no headless).
- **Resultado final:** **`15 PASSED, 0 FAILED`**, **`BOUNDS_WARNS = 0`**.
- **Capturas verificadas (`87` archivos PNG totales contando arranque limpio):**
  - Resoluciones verificadas: `1280×720` (`17` PNG), `1366×768` (`7` PNG), `1600×900` (`7` PNG), `1920×1080` (`9` PNG), `2560×1440` (`7` PNG), `2560×1080` (`7` PNG), `3440×1440` (`11` PNG), `1280×800` (`11` PNG), `1024×768` (`11` PNG en QA + captura adicional de `InventoryScreen`).
  - Flujo obligatorio verificado con pulsaciones reales de botón:
    1. `GAMEPLAY -> PAUSA`: pausa congeló al jugador (`delta = 0`) y a enemigos (`delta = 0`).
    2. `PAUSA -> INVENTARIO -> Inspección de arma -> Cerrar -> PAUSA -> Menu Pausa -> CONTINUAR -> GAMEPLAY`: `1` único botón `PAUSA` (cero duplicados) y posición exacta conservada (`delta < 0.01 px`).
    3. `PAUSA -> CONFIGURACIÓN -> PAUSA -> Menu Pausa -> CONTINUAR -> GAMEPLAY`: `1` único botón `PAUSA` y posición exacta conservada.
  - **Modelos 3D en render GPU real:** Capturas verificadas de choque melee (`Combat3D_Clash_1280x720.png` con `Rogue.glb` + `Skeleton_Rogue.glb` + armas en `BoneAttachment3D`) y transformación de Jefe Fase 2 (`Boss3D_Phase2_1280x720.png`). Verificación completa de catálogo (`verify_all_3d_catalog.gd`): `STYLES_3D_OK=true`, `WEAPONS_3D_OK=true`, `UNARMED_CLEAN=true`, `FOES_AND_15_BOSSES_3D_OK=true`.

## 4. Verificación de Reinicio de Guardados y Exportación Windows (`FASE 9 y FASE 10`)

- **Exportación Windows:** `exports/windows/EclipseElUltimoUmbral.exe` (`146,941,176` bytes / **`140.13 MB`**).
- **Prueba de campaña nueva limpia (`verify_clean_campaign.gd`):** **`17 PASSED, 0 FAILED`**. Confirma `0` partidas al arranque, ocultación de `CONTINUAR`, solo **`NUEVA PARTIDA` / `CONFIGURACIÓN` / `SALIR`**, inicio en Nivel 1 desarmado sin progreso previo, guardado/recarga funcional y posterior limpieza a `0` archivos.
- **Lanzamiento del EXE final:** Ejecutable verificado vivo y respondiendo (`EXE_ALIVE=True`, `RESPONDING=True`) manteniendo `user://saves/` vacío (`FINAL_SAVE_FILES_COUNT=0`).
- **Auditoría de dependencias (`check_missing_resources.py`):** **`0` recursos faltantes reales** (solo las 4 cadenas prefijo dinámicas y la aserción negativa de `login_screen.tscn`).

## 5. Observaciones / Advertencias Conocidas Documentadas

- En salida headless `--script` de Godot, `test_gameplay_runtime.gd` reporta un aviso no bloqueante de driver gráfico nulo (`ERROR: Parameter "material" is null.` en `material_storage.cpp:264`) durante limpieza y `4 ObjectDB instances were leaked at exit` / `2 resources still in use` al cerrar `SceneTree` de pruebas (no afecta en renderizado real ni falla aserciones).
- Los 15 jefes comparten 9 mallas humanoides/esqueleto base CC0 distintas (de los packs gratuitos CC0 verificados en Godot Store/Library), diferenciándose mediante equipamiento 3D izquierdo/derecho, escala, firma de ataques, aura lumínica y cambio de malla en Fase 3+ de `boss_10`.
