# Hoja de Ruta de Desarrollo — ECLIPSE: El Último Umbral

## Hitos Completados

1. **Migración completa a Godot 4.7.2 y marca oficial:** Identidad consolidada **ECLIPSE: El Último Umbral**, 15 mapas (10 principales + 5 secretos), 225 niveles, 15 jefes, 10 estilos de combate, 120 talentos en 10 ramas, 20 logros, 5 misiones y 4 finales.
2. **Sistema UI Responsive Centralizado (`ResponsiveLayout`):** Todas las pantallas, modales, diálogos, cinemáticas, paralaje, HUD de 5 zonas y escenario 3D adaptados a 16:9, 21:9 ultrawide, 16:10, 4:3 y redimensionado dinámico en vivo sin posiciones rígidas ni desbordamientos.
3. **Navegación de Pausa Limpia y Unificada:** Único botón `PAUSA` en HUD durante partida y único retorno `PAUSA` dentro de Inventario/Habilidades/Configuración abiertos desde Pausa, sin botones contradictorios y manteniendo el árbol pausado con posición exacta garantizada al pulsar `CONTINUAR`.
4. **Actualización Integral 3D CC0 (Godot Store / Asset Library):** Sustitución completa de los 36 `.glb` procedurales antiguos por modelos riggeados **KayKit Adventurers, Skeletons, Dungeon Remastered, Halloween Bits** y **Quaternius Universal Animation Library** (`assets/models3d/store_cc0/`), integrados en `Combat3DCatalog` y `Combat3DStage` con acople óseo `BoneAttachment3D`, ocultación de equipo base, carga bajo demanda y transformaciones 3D de Fase 2+ en jefes.
5. **Refactorización Profunda y Limpieza Auditada:** Extracción de `LevelStageBuilder`, `SecretMapEvaluator` y `Combat3DCatalog`; eliminación de código legacy Java/.dat y funciones muertas; eliminación de plugins sin uso (`dialogue_manager`, `phantom_camera`) y de cientos de assets huérfanos verificando `0` rutas rotas.
6. **Empaquetado Windows Final e Instalación Limpia:** Generación y validación de arranque de `exports/windows/EclipseElUltimoUmbral.exe` (`140.13 MB`), respaldo externo de seguridad y reinicio total de guardados activos y heredados para comenzar campaña completamente nueva desde cero.

## Próximos Pasos Opcionales

- Incorporar packs adicionales de modelos únicos de criatura/jefe si en el futuro se amplía la biblioteca CC0 o se aprueba adquisición de modelos específicos en Godot Asset Store para otorgar una silueta base irrepetible adicional a cada uno de los 15 jefes.
- Ampliar localización multi-idioma completa para los textos narrativos de `data/dialogues/` y `data/quests/`.
- Añadir pruebas visuales automatizadas continuas en CI sobre resoluciones extremas (`3440x1440` y `1024x768`) ante futuros añadidos de UI.
