# Registro de Recursos 3D de Terceros — ECLIPSE: El Último Umbral

Todos los activos 3D incorporados pertenecen a colecciones oficiales públicas bajo licencia **Creative Commons Zero (CC0 1.0 Universal Public Domain Dedication)**, inspeccionadas y reimportadas limpiamente en Godot Engine 4.7.2 dentro de `assets/models3d/store_cc0/`.

## 1. Catálogo de Paquetes Integrados y Licencias

| Paquete | Categoría | Autor | URL Oficial | Licencia | Atribución | Archivo de Licencia Local |
|---|---|---|---|---|---|---|
| **Universal Animation Library** | Animaciones humanoides glTF/GLB (`76–95` clips compatibles) | **Quaternius** | `https://store.godotengine.org/asset/quaternius/universal-animation-library/` | **CC0 1.0** (Dominio público, uso comercial y modificación permitidos) | No obligatoria | `assets/models3d/store_cc0/licenses/LICENSE_Quaternius_CC0.txt` |
| **KayKit : Character Pack - Adventurers** | Protagonistas riggeados (`Rogue`, `Rogue_Hooded`, `Knight`, `Barbarian`, `Mage`) + armas/escudos medievales | **Kay Lousberg (KayKit)** | `https://godotengine.org/asset-library/asset/2129` | **CC0 1.0** (Personal, educativo y comercial permitido) | No obligatoria | `assets/models3d/store_cc0/licenses/LICENSE_KayKit_Adventurers_CC0.txt` |
| **KayKit : Character Pack - Skeletons** | Enemigos y jefes no-muertos riggeados (`Skeleton_Warrior`, `Skeleton_Mage`, `Skeleton_Rogue`, `Skeleton_Minion`) + armas óseas | **Kay Lousberg (KayKit)** | `https://godotengine.org/asset-library/asset/2566` | **CC0 1.0** (Personal, educativo y comercial permitido) | No obligatoria | `assets/models3d/store_cc0/licenses/LICENSE_KayKit_Skeletons_CC0.txt` |
| **KayKit : Dungeon Remastered** | Escenografía 3D de presentación (estandarte carmesí, pilar decorado, antorcha encendida) | **Kay Lousberg (KayKit)** | `https://godotengine.org/asset-library/asset/2126` | **CC0 1.0** (Personal, educativo y comercial permitido) | No obligatoria | `assets/models3d/store_cc0/licenses/LICENSE_KayKit_Dungeon_CC0.txt` |
| **KayKit : Halloween Bits** | Escenografía gótica 3D (arco con reja, pilares, candelabros triples, farol) | **Kay Lousberg (KayKit)** | `https://godotengine.org/asset-library/asset/2224` | **CC0 1.0** (Personal, educativo y comercial permitido) | No obligatoria | `assets/models3d/store_cc0/licenses/LICENSE_KayKit_Halloween_CC0.txt` |

## 2. Integración en Escenas y Scripts Reales

- **Registro Central (`scripts/combat/combat_3d_catalog.gd`) y Escenario Híbrido (`scripts/combat/combat_3d_stage.gd`):** Se instancia dinámicamente dentro de `scenes/maps/main/level_arena.tscn` mediante `scripts/maps/level_arena.gd`.
- **10 Estilos de Combate del Protagonista (`STYLE_TO_HERO_MODEL`):**
  - `Rogue.glb`: *Duelist*, *Blood Reaper*
  - `Rogue_Hooded.glb`: *Shadow Hunter*, *Umbral Scribe*, *Void Monk*
  - `Knight.glb`: *Threshold Guardian*, *Solar Paladin*, *Iron Juggernaut*
  - `Barbarian.glb`: *Crimson Berserker*
  - `Mage.glb`: *Arcane Weaver*
- **4 Arquetipos Enemigos (`ENEMY_RIGS`):**
  - `scout` -> `Skeleton_Rogue.glb` + `Skeleton_Blade.gltf`
  - `turret` -> `Skeleton_Minion.glb` + `Skeleton_Crossbow.gltf`
  - `wraith` -> `Skeleton_Mage.glb` + `Skeleton_Staff.gltf`
  - `sentinel` -> `Skeleton_Warrior.glb` + `Skeleton_Axe.gltf` + `Skeleton_Shield_Large_A.gltf`
- **16 Armas Reales (`WEAPON_MODELS`) y Combate Desarmado:**
  - Todas las armas se acoplan en tiempo real a los nodos `BoneAttachment3D` (`handslot_r` y `handslot_l`). Al iniciar desarmado, `hide_builtin_gear()` oculta todas las mallas de equipo embebidas y reproduce animaciones `Unarmed_Melee_Attack_Punch_A/B` / `Kick`.
- **15 Jefes (`BOSS_RIGS` — 10 principales + 5 secretos):**
  - Cada jefe combina una malla base CC0 (`Barbarian`, `Knight`, `Mage`, `Rogue_Hooded`, `Skeleton_Warrior`, `Skeleton_Mage`, `Skeleton_Rogue`, `Skeleton_Minion`), una dupla única de arma principal y mano secundaria/escudo, escala propia (`0.92..1.12`), firma de animación exclusiva, color de aura en `accent_light` + anillo rúnico, y en `boss_10` (*Lord Vane*) transformación adicional a `Skeleton_Mage.glb` + espadón desde la Fase 3+.
  - *Nota de transparencia:* De los packs gratuitos CC0 disponibles sin compra de pago en la Store/Asset Library, se dispuso de 9 mallas base humanoides/esqueleto distintas; para individualizar los 15 jefes sin recurrir a modelos de pago no autorizados, cada jefe combina equipamiento 3D de mano izquierda/derecha, escala y puesta en escena propios.
- **Escenario 3D Gótico de Presentación (`stage/`):** `arch_gate.gltf`, `pillar.gltf`, `pillar_decorated.gltf.glb`, `torch_lit.gltf.glb`, `candle_triple.gltf`, `lantern_standing.gltf` y `banner_red.gltf.glb`. Los props decorativos adicionales se omiten automáticamente cuando `quality == "LOW"`.

## 3. Cambios Técnicos y Optimización Aplicada

1. **Sustitución integral de los 36 `.glb` procedurales antiguos** (`hero_3d.glb`, `weapons/`, `enemies/`, `bosses/` eliminados en FASE 7).
2. **Carga bajo demanda y caché (`_packed_cache`):** Solo se cargan los `.glb/.gltf` de la entidad y arma activas durante el choque o transformación de jefe.
3. **Ajuste de orientación y sombreado (`apply_rim_tint`):** Rotación de mano derecha (`180°` Y) para alinear filos y arcos KayKit, tonemapping `FILMIC`, reducción de emisión superficial a `0.14x` para conservar textura metálica/ósea y luz direccional calibrada (`0.82`).
4. **Control de calidad gráfica:** En calidad `LOW`, `MSAA_3D` pasa a `DISABLED`, se desactivan sombras de `DirectionalLight3D` y se omiten props góticos secundarios.
