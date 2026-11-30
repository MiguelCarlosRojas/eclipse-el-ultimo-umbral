# Informe de Reinicio de Guardados y Campaña Nueva — ECLIPSE: El Último Umbral

## 1. Auditoría de Ubicaciones de Guardado

Antes del reinicio (FASE 1 y FASE 10), se inspeccionaron todas las rutas locales de usuario:

- **Directorio activo (`user://` -> `user://\ECLIPSE- El Último Umbral`):**
  - `saves/`: `admin.json`, `admin.json.bak`, `slot_1.json`, `slot_1.json.bak`, `slot_2.json`, `slot_2.json.bak`, `slot_3.json`, `slot_3.json.bak` (`8` archivos).
  - Metadatos/ajustes previos: `profiles.json` (`984 B`), `settings.cfg` (`663 B`).
- **Directorios heredados eliminados del almacenamiento activo:**
  - `user://\ECOS DEL UMBRAL- El Bucle de las Sombras` (`11` archivos: `admin.json`, `slot_1.json`, `.bak`, `profiles.json`, `settings.cfg`, logs).
  - `user://\KRUNKER- El Bucle de las Sombras` (`10` archivos: `admin.json`, `.bak`, `profiles.json`, `settings.cfg`, config/logs).
  - `user://\Krunker` (`2` archivos).
  - `~/.krunker` (`3` archivos heredados Java: `savegame.dat`, `savegame.dat.pre_migration_bak`, `savegame_exported.json`).

## 2. Copia de Seguridad Externa

Antes de borrar el progreso activo, todas las carpetas anteriores quedaron respaldadas fuera del proyecto y fuera de `exports/` en:
- `backups/ECLIPSE_Backup_20261130\app_userdata\` (respaldo FASE 2)
- `backups/ECLIPSE_Backup_20261130\saves_final_pre_reset\` (respaldo final previo al borrado en FASE 10)

Ninguno de estos respaldos está incluido dentro de `exports/windows/EclipseElUltimoUmbral.exe` ni se carga automáticamente.

## 3. Eliminación del Progreso Anterior y Código de Autorescate

1. **Bloqueo permanente de autorescate heredado (`scripts/autoload/save_manager.gd`):** Se eliminaron `LEGACY_APP_DIR_NAMES`, `_migrate_previous_userdata_folder()`, `has_legacy_java_export()`, `_try_import_legacy_java_save()`, `import_legacy_java_save_force()` e `import_legacy_dict()`. El Menú Principal carece por completo de botones o flujos `.dat`.
2. **Conservación íntegra del sistema de guardado:** `SaveManager` (`SAVE_VERSION = 4`), validación `_validate_save_dict()`, guardado atómico `.tmp -> .json + .bak`, `list_available_save_slots()`, `has_valid_campaign_save()`, `start_new_campaign()`, checkpoints y configuración `settings.cfg` permanecen 100% operativos.
3. **Borrado total del almacenamiento activo:** Se vació `user://saves/` (`0` archivos), se eliminaron `profiles.json` y `settings.cfg` previos y se eliminaron los 4 directorios legacy enumerados en el apartado 1.

## 4. Verificación de Arranque Limpio y Nueva Campaña (`17 PASSED, 0 FAILED`)

Ejecutado sobre almacenamiento limpio (`scratch/verify_clean_campaign.gd` + lanzamiento del ejecutable final `EclipseElUltimoUmbral.exe`):

- **Primer arranque detecta cero partidas:** `list_available_save_slots()` vacío (`0` archivos), `has_valid_campaign_save() == false`.
- **Menú Principal limpio:** `CONTINUAR` y `DiaryDock` ocultos (`visible = false`); únicamente visibles **`NUEVA PARTIDA`**, **`CONFIGURACIÓN`** y **`SALIR`** (verificado visualmente en `MainMenu_FreshInstall_1280x720.png`).
- **Creación e inicialización de Nueva Campaña:** Solicita nombre del viajero y permite elegir entre los **10 Estilos de Combate**; inicializa Nivel `1`, `0 EXP`, inventario vacío, héroe desarmado sin armadura, `0` talentos, mapas secretos ocultos, `0` finales desbloqueados y desbloqueos progresivos reiniciados; persiste y recarga limpiamente al guardar, tras lo cual se volvió a dejar `user://saves/` con **`0` archivos**.
- **Ejecución de `EclipseElUltimoUmbral.exe`:** Arrancó en ventana sin fallos (`EXE_ALIVE=True`, `RESPONDING=True`) manteniendo **`FINAL_SAVE_FILES_COUNT=0`**.
