# Historia, Decisiones y Finales — ECLIPSE: El Último Umbral

## 1. Decisiones Irreversibles (`data/dialogues/decisions.json`)

| ID | Momento de Campaña | Consecuencia Narrativa Real |
|---|---|---|
| `dec_hospital_ambush` | Sector del Hospital | Determina emboscada y supervivencia en el escuadrón (*Marcus* / *Sora* / *Valeria*) |
| `dec_sanatorium_valve` | Sanatorio Subterráneo | La opción `2` provoca la muerte irreversible de *Dante*, bloqueando el Final Bueno |
| `dec_mother_cell` | Reino de los Ausentes (`map_9`) | Rescate o pérdida de *Doña Carmen* |
| `dec_partner_citadel` | Ciudadela del Villano (`map_10`) | Rescate de *Elena* o sacrificio fatal (`TRAGIC_ENDING`) |

## 2. Notas y Salas Secretas (`data/dialogues/notes.json`)

- Las notas coleccionables en escenario se proyectan en plataformas alcanzables y se leen pausando el juego (`NoteOverlay`) mediante `[E]`.
- En el Hospital de San Vesper (`map_4`), reunir las notas médicas (`note_4`, `note_4b`, `note_4c`) y activar la terminal oculta abre el mundo secreto `secret_1` (*El Archivo de las Voces*).

## 3. Reglas de Evaluación de Finales (`scripts/autoload/narrative_manager.gd`)

| Ending ID | Título | Condición Verificada en `evaluate_ending` |
|---|---|---|
| `PERFECT_ENDING` | El Futuro Perfecto | 100% niveles principales/secretos, habilidades, logros, jefes, familia y 4 aliados vivos; genera epílogo familiar |
| `GOOD_ENDING` | Unidos hasta el Final | Protagonista, Elena, Doña Carmen y **los 4 aliados vivos** tras conquistar la Ciudadela |
| `TRAGIC_ENDING` | El Último Sacrificio | Sacrificio fatal en `dec_partner_citadel` o caída de pareja manteniendo equipo |
| `LOOP_ENDING` | El Bucle Infinito | Escuadrón y seres amados caídos; el bucle se reinicia bajo el dominio de Vane |

## 4. Confidencialidad de la Galería (`scripts/ui/endings_gallery.gd`)

- `UnlockManager` mantiene `endings_gallery` **totalmente oculto en el Menú Principal** mientras `NarrativeManager.unlocked_endings.is_empty()` sea verdadero.
- Únicamente tras completar la cinemática de un desenlace real (`CutscenePlayer` -> `NarrativeManager.confirm_ending_completed`) se desbloquea el icono de **Crónica de Finales** en el DiaryDock del menú.
- Dentro de la galería, todo final no desbloqueado muestra categoría `"DESCUBRIMIENTO PENDIENTE"`, título `"Final Desconocido"` y texto sin spoilers hasta que el jugador lo alcance.
