# Sistema de Guardado, Puntos de Control y Formularios — ECLIPSE: El Último Umbral

## 1. Formato y Ranuras (`scripts/autoload/save_manager.gd`)

- **Versión de esquema:** `SAVE_VERSION := 4` bajo `user://saves/<slot_id>.json` con escritura atómica (`.tmp` + `.bak`) y recuperación automática.
- **Sin interfaz heredada de importación `.dat`:** Se eliminó completamente del Menú Principal y de los formularios de Nueva Partida el botón y texto `"Importar partida anterior (.dat exportado)"` (`BtnImportJava`). Los guardados existentes y las ranuras locales se cargan y conservan sin interferencias.
- **Migración transparente de estilo:** Al cargar una partida o perfil previo, `selected_character_id` se normaliza automáticamente a través de `CombatStyleRegistry.normalize_style_id(...)`.

## 2. Formulario de Nueva Campaña y «Nombre del Viajero» (`main_menu.gd`, `main_menu.tscn`)

- Al abrir `NewGameModal`, el campo `AliasEdit` (*Nombre del Viajero*) recibe automáticamente el foco del teclado (`_focus_alias_edit`), muestra cursor parpadeante (`caret_blink = true`) y borde dorado de foco (`LineEdit/styles/focus` en `dark_fantasy_theme.tres`).
- Soporta entrada completa de texto, caracteres españoles con tildes/eñes (`áéíóúüñ`), selección, retroceso (`Backspace`), navegación por teclado y confirmación mediante `Enter`.
- **Validación no vacía:** Impide confirmar una campaña con alias vacío o compuesto únicamente de espacios, alertando al jugador en `WarnLabel` y restaurando el foco sobre `AliasEdit`.
- El alias ingresado se persiste tanto en `profiles.json` como en el archivo JSON `v4` de la ranura elegida y se restaura íntegro al recargar.

## 3. Puntos de Control (`Checkpoint`) y Ajustes

- **Checkpoints y Guardado Manual:** `LevelArena.build_checkpoint_snapshot()` conserva `level_id`, coordenadas exactas `(player_x, player_y)`, salud, vidas, puntuación, tiempo transcurrido, enemigos derrotados, coleccionables recogidos y sellos rúnicos activados.
- **Ajustes (`user://settings.cfg`):** Guarda volumen por bus, resolución, pantalla completa, VSync, calidad gráfica, partículas, sombras, sacudida de cámara, reducción de movimiento y reasignación de controles (`InputMap`).
