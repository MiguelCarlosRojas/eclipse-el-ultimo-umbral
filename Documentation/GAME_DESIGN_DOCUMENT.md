# Documento de Diseño de Juego (GDD) — ECLIPSE: El Último Umbral

## 1. Visión General

- **Título:** ECLIPSE: El Último Umbral
- **Estudio / Publicador:** Eclipse Studio
- **Género:** Acción-Plataformas 2D, Aventura RPG y Terror Psicológico
- **Motor:** Godot Engine 4.7.2 (`gl_compatibility`, `1280x720` `canvas_items`)
- **Identidad visual:** Fantasía oscura de obsidiana, bronce envejecido, oro antiguo, marfil hueso y carmesí espectral.

## 2. Premisa Narrativa

*Vane, El Señor del Bucle*, fractura la línea temporal bajo un eclipse perpetuo, encerrando a **Elena** y **Doña Carmen** junto con el escuadrón aliado en una espiral de 10 mundos corruptos y 5 planos secretos. El protagonista parte desarmado a través de cada sector, desbloquea armas únicas de cada mundo, descubre fragmentos documentales, toma decisiones irreversibles y decide si rompe el ciclo para siempre.

## 3. Protagonistas Jugables (`data/characters/characters.json`)

Las clases definen atributos base, tinte de personaje y estadísticas iniciales, totalmente desacoplados de la posesión de armas:

| ID | Nombre Visible | Título / Rol | Apariencia Desarmada Base |
|---|---|---|---|
| `el_primo` | El Primo | Guardián del Umbral (equilibrado) | `assets/images/characters/protagonist/unarmed/protagonist_unarmed_idle_0.png` |
| `el_jony` | El Jony | Escolta Nocturno (agilidad) | `assets/images/characters/protagonist/unarmed/protagonist_unarmed_idle_0.png` |
| `carlitos` | Carlitos | Explorador del Velo (táctico) | `assets/images/characters/protagonist/unarmed/protagonist_unarmed_idle_0.png` |

## 4. Personajes Secundarios y Antagonista

- **Familia a rescatar:** *Elena* (pareja) y *Doña Carmen* (madre).
- **Escuadrón aliado (4 supervivientes):** *Marcus*, *Sora*, *Valeria* y *Dante* (`allies_data`). Sus vidas dependen directamente de decisiones como `dec_sanatorium_valve` y `dec_partner_citadel`.
- **Antagonista principal:** *Vane, El Señor del Bucle* (`boss_10`, Ciudadela del Villano, con forma real final en `secret_5` como `secret_boss_5`).

## 5. Estructura de Mundos y Arsenal Signature

- **10 Mapas Principales (`map_1` .. `map_10`, 20 niveles cada uno = 200 etapas):**
  1. Bosque de los Primeros Ecos (*Arco de Roble Ancestral*)
  2. Ciudad de las Mareas (*Sable de la Marea Roja*)
  3. Minas del Silencio (*Martillo Sísmico de Basalto*)
  4. Hospital de San Vesper (*Bisturí Voltaico Estéril*)
  5. Distrito Carmesí (*Cañón de Sangre*)
  6. Bosque Sepultado (*Guadaña del Sepulcro*)
  7. Catedral de los Juramentos (*Lanza Glacial de los Votos*)
  8. Fortaleza Helada (*Mandoble de Ceniza Eterna*)
  9. Reino de los Ausentes (*Códice de los Ecos*)
  10. Ciudadela del Villano (*Espada Rompe-Bucles*)
- **5 Mapas Secretos (`secret_1` .. `secret_5`, 5 niveles cada uno = 25 etapas):**
  Desbloqueables mediante notas ocultas, llaves, contrarreloj, amuletos familiares y derrota de los 4 jefes secretos previos; cada plano custodia un arma secreta única (*Códice*, *Aguja Carmesí Cero*, *Revólver de Riel*, *Látigo de Floración Lunar* y *Segadora del Último Eclipse*).
