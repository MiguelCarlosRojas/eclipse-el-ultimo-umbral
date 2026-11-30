# Informe de Diseño Responsive y Navegación — ECLIPSE: El Último Umbral

## 1. Sistema Centralizado (`ResponsiveLayout`)

Se implementó `scripts/ui/components/responsive_layout.gd` (`class_name ResponsiveLayout`) como núcleo compartido por todas las interfaces 2D, modales, diálogos, HUD y el escenario 3D:

- **Breakpoints y métricas dinámicas (`get_metrics`):**
  - `COMPACT`: ancho `< 1100 px` o alto `< 640 px` (aspectos estrechos/pequeños).
  - `STANDARD`: `16:9` y `16:10` estándar (`1280x720..1580 px`).
  - `ULTRAWIDE`: relación de aspecto `>= 2.02` (`2560x1080`, `3440x1440`, QHD).
  - Calcula márgenes proporcionales (`margin_x = clamp(2.2% * w, 14..40)`, `margin_y = clamp(2.4% * h, 12..28)`), `content_max_w <= 1520 px`, `is_tall` (`aspect < 1.68` para 16:10 y 4:3) e `is_ultrawide`.
- **Utilidades reutilizables:**
  - `apply_screen_frame()`: centra contenedores principales con ancho máximo ergonómico en pantallas ultrawide y aprovechamiento óptimo en pantallas compactas.
  - `fit_modal()` y `fit_dialog()`: adaptan ventanas emergentes e inspecciones dentro de los límites del viewport.
  - `compute_grid_columns()`: recalcula columnas en grillas de cartas según ancho útil real.
  - `fit_cover_rect()` y actualización continua vía `bind_resize(node, callback)` conectado a `Viewport.size_changed`.
  - Corrección de `UIAnimator`: guarda `has_non_origin_anchor` para impedir deriva de posición en nodos anclados.

## 2. Correcciones Específicas de Interfaces y Flujo de Pausa

- **Pantallas adaptadas:** `Boot`, `MainMenu`, `StyleSelectionModal`, `MapSelection`, `InventoryScreen`, `ItemInspectModal`, `SkillTree`, `AchievementsScreen`, `EndingsGallery`, `SettingsScreen`, `CutscenePlayer`, `NotificationLayer`, `LevelArena` (cobertura de paralaje ante cualquier relación de aspecto), `Combat3DStage` (encuadre y ancho del banner 3D) y `GameHUD` (5 zonas distribuidas + modales de Pausa, Nota, Decisión, Victoria y Derrota + presentación temporal de capítulo).
- **Corrección descubierta durante inspección visual 4:3 (`InventoryScreen`):** Las etiquetas de título y sub-rareza de cada carta carecían de `autowrap_mode`, lo que empujaba las cartas más allá del ancho útil en `1024x768` produciendo barra de desplazamiento horizontal. Se activó `AUTOWRAP_WORD_SMART`, `SCROLL_MODE_DISABLED` horizontal y `compute_grid_columns(right_w, 340.0, 12.0, 1, 3)`.
- **Eliminación de botones duplicados de Pausa:**
  - Durante gameplay existe un único botón `PAUSA` en el HUD (esquina superior derecha).
  - El Menú de Pausa central incluye `CONTINUAR`, `INVENTARIO` (condicional a desbloqueo), `HABILIDADES` (condicional), `CONFIGURACIÓN`, `GUARDAR PARTIDA`, `REINICIAR NIVEL`, `VOLVER AL MENÚ PRINCIPAL` y `SALIR`.
  - Al abrir `Inventario`, `Habilidades` o `Configuración` desde el Menú de Pausa (`setup_context(true)`), se eliminaron los botones redundantes `"VOLVER A PAUSA"` / `"VOLVER AL JUEGO"` (`BtnResumeGame`), exponiendo **estrictamente un único botón `PAUSA`** que retorna al Menú de Pausa mientras `get_tree().paused = true` mantiene al mundo completamente congelado.
  - Flujo verificado en vivo: `GAMEPLAY -> PAUSA -> INVENTARIO -> Inspección -> Cerrar -> PAUSA -> Menu Pausa -> CONTINUAR -> GAMEPLAY` (e igual con `CONFIGURACIÓN`), preservando la posición exacta del jugador (`delta < 0.01 px`).

## 3. Resoluciones Verificadas con Captura Real GPU

Todas las resoluciones obligatorias fueron renderizadas con el motor gráfico activo (`OpenGL 3.3 Compatibility`), generando **`86` capturas PNG** auditadas sin desbordamientos (`BOUNDS_WARNS=0`):

| Resolución | Proporción | Estado Visual y Geométrico |
|---|---|---|
| `1280 × 720` | `16:9` | `PASS` (`0` desbordes en todas las pantallas + Pausa + Inventario + 3D Clash + Jefe Fase 2) |
| `1366 × 768` | `16:9` | `PASS` (`0` desbordes en todas las pantallas UI) |
| `1600 × 900` | `16:9` | `PASS` (`0` desbordes en todas las pantallas UI) |
| `1920 × 1080` | `16:9` | `PASS` (`0` desbordes en todas las pantallas UI + Modales) |
| `2560 × 1440` | `16:9` | `PASS` (`0` desbordes en todas las pantallas UI) |
| `2560 × 1080` | `21:9` | `PASS` (`0` desbordes; marco centrado ergonómico en ultrawide) |
| `3440 × 1440` | `21:9` | `PASS` (`0` desbordes; `MainMenu`, `MapSelection`, `Inventory`, `GameplayHUD`, `PauseMenu` verificados) |
| `1280 × 800` | `16:10` | `PASS` (`0` desbordes en pantallas, modales, HUD y Pausa) |
| `1024 × 768` | `4:3` | `PASS` (`0` desbordes tras corregir wrap en `InventoryScreen`; también validado redimensionamiento en vivo de ventana OS) |
