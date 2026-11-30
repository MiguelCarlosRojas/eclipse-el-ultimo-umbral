# Guía de Interfaz, Árbol Gráfico y Navegación Contextual — ECLIPSE: El Último Umbral

## 1. Paleta y Tema Maestro (`resources/themes/dark_fantasy_theme.tres`)

- **Obsidiana profunda / Carbón nocturno / Carmesí / Oro envejecido / Marfil hueso**, con estilo explícito de foco dorado en `LineEdit/styles/focus`, resaltado de selección `LineEdit/colors/selection_color` y color de placeholder legible.

## 2. Menú Principal y Selección Visual de 10 Estilos (`main_menu.gd`, `style_selection_modal.gd`)

- Mantiene cero personajes en escena de menú principal, navegación inferior izquierda (`BottomLeftNav`) y título atmosférico a la derecha (`RightShowcase`).
- En `NewGameModal`: eliminado todo rastro de importación `.dat`, campo funcional `AliasEdit` ("Nombre del Viajero"), selector con los **10 Estilos de Combate** (sin prefijos antiguos) y botón **`10 ESTILOS ›`** que despliega `StyleSelectionModal`.
- **`StyleSelectionModal` (`scripts/ui/style_selection_modal.gd`):** Panel centrado de dos columnas (lista de 10 estilos a la izquierda; descripción, estadísticas comparativas, evasión/moveset, habilidades del estilo y compatibilidad honesta de armas `✔ Poseída` vs `🔒 Por descubrir` a la derecha + botón `CONFIRMAR ESTILO`).

## 3. Interfaz Interactiva del Árbol de Habilidades (`scripts/ui/skill_tree.gd`)

- **Mapa gráfico espacial de 10 ramas × 12 nodos (120 talentos):** Distribución geométrica garantizada sin superposición de nodos (`overlaps = 0`, separación mínima horizontal/vertical en rejilla por carril) y dibujo vectorial dinámico de aristas de prerrequisito en `GraphEdgeLayer` (dorado/color de rama cuando el padre está desbloqueado).
- **Controles de exploración:** Arrastrar con el ratón (`pan`), rueda o botones `-` / `+` (`zoom` 45%–145%), botón `CENTRAR`, pestañas de filtro por cada una de las 10 ramas + búsqueda en tiempo real.
- **Inspector Lateral:** Al seleccionar cualquier talento muestra nivel requerido (verde/rojo), puntos necesarios, prerrequisito, acumulado real del efecto en partida, estrellas de sinergia (`★ SINERGIA ACTIVA +15%`) y botón `DESBLOQUEAR`.

## 4. Navegación Contextual en Partida (`GameHUD` + `GameManager`)

- **Flujo correcto sin pérdida de estado (`GAMEPLAY -> PAUSA -> INVENTARIO / HABILIDADES / CONFIGURACIÓN -> VOLVER A PAUSA / VOLVER AL JUEGO`):**
  - Desde `PauseOverlay` o mediante atajos `[I]` / `[K]` en juego, `GameHUD._open_contextual_overlay()` mantiene el árbol de `LevelArena` intacto y pausado (`get_tree().paused = true`), montando la pantalla destino en un `CanvasLayer` superior con `PROCESS_MODE_ALWAYS` (`layer = 35`).
  - Las pantallas contextuales (`InventoryScreen`, `SkillTree`, `SettingsScreen`) adaptan automáticamente su cabecera mostrando **`VOLVER A PAUSA`** y **`VOLVER AL JUEGO`** cuando se abren desde partida activa, y **`VOLVER AL MENÚ PRINCIPAL`** cuando se abren desde el Menú Principal.
  - Al volver de la subpantalla o pulsar `ESC`, el juego no destruye la escena del nivel ni regresa al Menú Principal: restaura el menú de Pausa o reanuda exactamente en las mismas coordenadas, salud, enfriamientos y estado de enemigos/jefes.
