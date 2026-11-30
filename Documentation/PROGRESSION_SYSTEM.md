# Sistema de Progresión, Estilos de Combate y Árbol de 120 Talentos — ECLIPSE: El Último Umbral

## 1. Sistema Centralizado de Desbloqueo (`UnlockManager`)

Al iniciar una **Nueva Partida** (`ProgressionManager.reset_all()`), el jugador comienza desarmado (`equipped_weapon_id = ""`, inventario vacío), desbloqueando sistemas únicamente mediante hitos reales en partida (`inventory`, `weapons`, `skills`, `achievements`, `endings_gallery`). Los **5 Mapas Secretos** permanecen ocultos hasta cumplir su descubrimiento real (`check_secret_map_unlocks()`).

## 2. Los 10 Estilos de Combate y Compatibilidad de Armas (`CombatStyleRegistry`)

- **Catálogo en `data/styles/combat_styles.json`:**
  1. `duelist` (*Duelista de Acero*)
  2. `threshold_guardian` (*Guardián del Umbral*)
  3. `crimson_berserker` (*Berserker Carmesí*)
  4. `shadow_hunter` (*Cazador de Sombras*)
  5. `runic_arcanist` (*Arcanista Rúnico*)
  6. `wandering_explorer` (*Explorador Errante*)
  7. `void_monk` (*Monje del Vacío*)
  8. `tactical_sentinel` (*Centinela Táctico*)
  9. `blade_dancer` (*Danzante de Cuchillas*)
  10. `abyss_watcher` (*Vigía del Abismo*)
- **Regla estricta sin regalos:** Seleccionar cualquier estilo de combate nunca entrega ni desbloquea armas no obtenidas en campaña. `ProgressionManager.equip_item()` verifica `CombatStyleRegistry.is_weapon_compatible(item_id, selected_character_id)`, rechazando armas incompatibles con notificación clara y conservando el objeto en inventario.
- **Compatibilidad de partidas antiguas:** `CombatStyleRegistry.normalize_style_id()` migra internamente IDs heredados (`el_primo` → `threshold_guardian`, `el_jony` → `shadow_hunter`, `carlitos` → `wandering_explorer`) sin mostrar prefijos en ninguna pantalla.

## 3. Árbol Expansivo de Habilidades y Talentos (10 Ramas • 120 Nodos)

- **Definición (`data/skills/skills.json`, `scripts/data/data_models.gd`):** Exactamente **120 talentos únicos** repartidos equitativamente (12 nodos por rama) en **10 ramas**: `SURVIVAL`, `COMBAT`, `AGILITY`, `DEFENSE`, `UNARMED`, `WEAPONS`, `RANGED`, `ENERGY`, `SUPPORT` y `THRESHOLD`, preservando los 16 IDs base (`surv_1..4`, `com_1..4`, `exp_1..4`, `sup_1..4`) integrados en sus ramas.
- **Validación estricta (`ProgressionManager.can_unlock_skill`):** Verifica nivel mínimo del héroe (`level >= required_level`), puntos disponibles (`available_skill_points >= cost`) y prerrequisitos del grafo (`required`).
- **Aplicación funcional real (`_rebuild_skill_effects`):** Todos los nodos afectan estadísticas y mecánicas reales en `ProgressionManager`, `Player`, `PlayerCombatController` y `LevelArena` (`max_hp_flat`, `damage_flat`, `defense_flat`, `speed_flat`, `regen_flat`, `damage_reduction_pct`, `status_resist_pct`, `invuln_add`, `crit_chance_add`, `crit_damage_add`, `unarmed_dmg_pct`, `ranged_dmg_pct`, `heavy_dmg_pct`, `air_dmg_pct`, `special_dmg_pct`, `boss_dmg_pct`, `execute_bonus_pct`, `combo_speed_pct`, `dodge_cd_pct`, `special_cd_pct`, `stun_add`, `lifesteal_add`, `heal_mult_pct`, `exp_mult_add`, `kill_heal_hp`).
- **Sinergia de Estilo (+15%):** Los talentos cuya lista `synergy_styles` coincide con el estilo activo del jugador otorgan un multiplicador automático adicional de `+15%` en su efecto.

## 4. Misiones, Arsenal y Logros

- 5 misiones principales (`data/quests/quests.json`), 34 objetos en `data/items/items.json`, 17 perfiles de arma (`weapons.json`) y 20 logros (`achievements.json`).
