# Sistema Procedural de Combate, IA Táctica y Perfiles de Jefes

**Proyecto:** `ECLIPSE: El Último Umbral`  
**Motor:** Godot Engine 4.7.2 + GDScript  
**Última actualización:** 2026-11-30  

---

## 1. Arquitectura de Ejecución Real en Tiempo Real

El combate enemigo y de jefes sintetiza especificaciones bajo demanda (`ProceduralAttackEngine` + `BossCombatProfiles`) y las ejecuta paso a paso mediante colas secuenciales (`_step_queue`) en [`enemy.gd`](../scripts/enemies/enemy.gd) y [`boss.gd`](../scripts/bosses/boss.gd), apoyándose en nodos de ejecución reales:

1. **Percepción y Estado Táctico ([`EnemyAIController`](../scripts/ai/enemy_ai_controller.gd)):** Raycast físico real en capa 1, memoria temporal, estímulos sonoros y coordinación por bioma sin *wallhack*.
2. **Telegrafiado Visual Obligatorio ([`TelegraphFX`](../scripts/combat/telegraph_fx.gd)):** Indicadores `aim_line`, `melee_arc`, `ring`, `counter` y `beam` antes del impacto (`telegraph >= 0.28s`).
3. **Ejecutores Físicos Reales (28 ejecutores en `enemy.gd`):**
   - **Físicos:** `melee_single`, `melee_multi`, `melee_charged`, `melee_spin`, `melee_sweep`, `melee_slam`, `melee_slam_jump`, `melee_uppercut`, `melee_grab`, `melee_counter`.
   - **Distancia:** `ranged_direct`, `ranged_burst`, `ranged_fan`, `ranged_circular`, `ranged_zone`.
   - **Desplazamiento:** `move_dash`, `move_pounce`, `move_high_drop`, `move_strafe`, `move_backstab`, `move_retreat`.
   - **Especiales:** `special_explosion`, `special_wave`, `special_summon` (invoca [`SummonedWispFX`](../scripts/combat/summoned_wisp_fx.gd)), `special_chain`, `special_trap` ([`HazardZoneFX`](../scripts/combat/hazard_zone_fx.gd)), `special_env`, `special_combined`.
4. **Proyectiles y Pooling ([`ProjectilePool`](../scripts/combat/projectile_pool.gd) + [`projectile.gd`](../scripts/game/projectile.gd)):** Hasta `MAX_ACTIVE_PROJECTILES = 140`, preservando el tinte por elemento/ataque (`spec.tint`), `curved_bezier`, `diagonal`, `wall_ricochet`, `limited_homing`, `compound_split` y `area_mult`.
5. **9 Ejecutores Exclusivos de Jefe + Fase 2+ 3D (`boss.gd` + `Combat3DStage`):** `boss_slam`, `boss_charge`, `boss_beam`, `boss_ring`, `boss_zone`, `boss_summon`, `boss_vortex`, `boss_combo` y `boss_barrage`, además de 120 familias únicas no compartidas entre los 15 jefes y animaciones 3D sincronizadas al pasar a Fase 2+.

---

## 2. Combinatoria Verificada y Auditorías Masivas por Lotes

Las configuraciones se generan bajo demanda (`build_spec_by_linear_index`, `build_boss_spec_by_linear_index`) sin almacenar millones de objetos en memoria. El cálculo completo incluye familia, trayectoria, velocidad, ritmo, patrón, elemento, dispersión, escala de área (`AREA_TIERS`, 3), altura (`HEIGHT_TIERS`, 3), puntería (`AIM_MODES`, 4) y seguimiento (`followup`), validado semánticamente con deduplicación real:

| Perfil / Arquetipo | Capacidad Legal Calculada | Muestra Auditada | Tasa de Duplicados Medida |
|---|---:|---:|---:|
| **`scout`** | **111,974,400** | 120,000 | **0.0000** (100% ejecutables, 20/20 familias) |
| **`turret`** | **78,382,080** | 120,000 | **0.0000** (100% ejecutables, 14/14 familias) |
| **`wraith`** | **106,375,680** | 120,000 | **0.0000** (100% ejecutables, 19/19 familias) |
| **`sentinel`** | **100,776,960** | 120,000 | **0.0000** (100% ejecutables, 18/18 familias) |
| **15 Jefes (`boss_1..10`, `secret_boss_1..5`)** | **11,059,200 c/u** | 40,000 c/u | **0.0000** (120 familias únicas entre sí) |

En combate vivo continuo (`verify_phase2.gd` y `verify_phase3.gd`), los enemigos ejecutaron 10–12 firmas distintas entre 6–8 ejecutores reales sin bucles de repetición, y los jefes ejecutaron transiciones reales de 3 y 4 fases (`boss_1`, `boss_5`, `boss_10` Vane, `secret_boss_5`) con `0` errores de script.
