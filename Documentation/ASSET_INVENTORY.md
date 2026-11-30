# Inventario de Assets 2D/3D/Audio — ECLIPSE: El Último Umbral

Inventario consolidado sobre `assets/` (**633 archivos activos** excluyendo `.import`: **597 recursos 2D/UI/Audio/Shaders** + **36 modelos 3D glTF 2.0 `.glb` riggeados**).

## Resumen por Categoría

| Categoría | Archivos | En uso activo en escenas/datos/scripts | Notas |
|---|---:|---:|---|
| 1. Characters (2D Sprites & Portraits) | 109 | 105 | Separa `unarmed/` vs armado y retratos narrativos |
| 2. Enemies (2D Spritesheets) | 12 | 12 | 4 arquetipos × 3 estados (`idle`, `attack`, `hurt`) |
| 3. Bosses (2D Sprites) | 16 | 16 | 10 principales + 5 secretos + fases de Vane |
| 4. Buildings | 19 | 0–3 | Retirados como fondos duplicados en arenas |
| 5. Backgrounds | 20 | 16 | 1 fondo único limpio por mundo + menú (`Parallax2D` con espejo) |
| 6. Tilesets | 23 | 16 | Tilesets de bioma activos en `TileMapLayer` |
| 7. GUI | 99 | 15 | Tema oscuro, botones y marcos |
| 8. Icons | 199 | 28 | Iconos RPG de armas, objetos y ramas |
| 9. Weapons (2D Icons) | 22 | 16 | Corresponden 1:1 con `weapons.json` |
| 10. Outfits | 16 | 8 | Armaduras y vestimentas |
| 11. Items | 12 | 11 | Pociones, reliquias y llaves |
| 12. Effects | 3 | 2 | Hojas de impacto y decals |
| 13. Environment | 7 | — | Ya no se incrustan hojas multi-árbol sin recortar detrás de niveles |
| 14. Audio | 40 | 33 | Música y SFX |
| **15. Modelos 3D (`assets/models3d/*.glb`)** | **36** | **36** | **`hero_3d.glb` + 16 armas + 4 enemigos + 15 jefes (`Skeleton3D` + PBR multi-material + `AnimationPlayer`)** |

## Desglose de Modelos 3D Riggeados (`assets/models3d/`)

- **Protagonista 3D:** [`assets/models3d/hero_3d.glb`](../assets/models3d/hero_3d.glb) — Armadura oscura, capa carmesí, visor luminoso, esqueleto `Skeleton3D` de 16 huesos con socket `Hand_R` para `BoneAttachment3D` y 13 clips de animación de combate (`idle`, `punch_combo`, `kick_spin`, `heavy_slam`, `air_strike`, `weapon_slash_light`, `weapon_slash_heavy`, `weapon_spear_thrust`, `weapon_whip_lash`, `dodge_roll`, `block_guard`, `hit_recoil`, `finisher`). *(Nota de transparencia técnica: generados proceduralmente en glTF 2.0 `.glb` con materiales PBR sRGB->Lineal multi-zona para integración nativa en Godot 4.7.2, reemplazables directamente por mallas de artista manteniendo los mismos nombres de archivo y hueso `Hand_R`.)*
- **16 Armas 3D acoplables (`assets/models3d/weapons/`):** `weapon_rusty_blade.glb`, `weapon_oak_bow.glb`, `weapon_tidal_blade.glb`, `weapon_seismic_hammer.glb`, `weapon_voltaic_scalpel.glb`, `weapon_plasma_rifle.glb`, `weapon_spectral_scythe.glb`, `weapon_oath_halberd.glb`, `weapon_glacial_lance.glb`, `weapon_ashen_greatsword.glb`, `weapon_chronos_edge.glb`, `weapon_echo_tome.glb`, `weapon_crimson_injector.glb`, `weapon_rail_revolver.glb`, `weapon_lunar_bloom_whip.glb`, `weapon_eclipse_reaver.glb`.
- **4 Arquetipos Enemigos 3D (`assets/models3d/enemies/`):** `enemy_scout_3d.glb`, `enemy_turret_3d.glb`, `enemy_wraith_3d.glb`, `enemy_sentinel_3d.glb`.
- **15 Jefes 3D únicos con Fase 2+ (`assets/models3d/bosses/`):** `boss_1_3d.glb` .. `boss_10_3d.glb` y `secret_boss_1_3d.glb` .. `secret_boss_5_3d.glb`, cada uno con armamento propio, corona/cuernos/alas desplegables y clips `idle_p1`, `transform_p2`, `idle_p2`, `boss_slam_3d`, `boss_beam_3d`, `boss_charge_3d`, `boss_nova_3d` y `hit_recoil`.
