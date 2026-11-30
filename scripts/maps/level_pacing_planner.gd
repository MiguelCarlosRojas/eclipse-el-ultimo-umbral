class_name LevelPacingPlanner
extends RefCounted

## Plans expansive 9-to-12-sector world progression, progressive difficulty curve,
## environmental puzzle mechanisms, moving/fragile obstacle density, and real telemetry
## tracking exploration, combat, obstacles, platforming, side quests, and boss time.

const TARGET_CAMPAIGN_MINUTES := 90

const PHASE_BLUEPRINT := [
	{"id": "entry", "name": "Entrada al Mundo", "minutes": 5},
	{"id": "early_explore", "name": "Exploración Inicial", "minutes": 8},
	{"id": "platform_zone", "name": "Zona de Plataformas y Escalada", "minutes": 10},
	{"id": "skirmish", "name": "Zona de Enemigos y Emboscada", "minutes": 10},
	{"id": "first_trial", "name": "Primera Prueba de Habilidad", "minutes": 8},
	{"id": "obstacles", "name": "Zona de Obstáculos y Trampas", "minutes": 10},
	{"id": "deep_explore", "name": "Exploración Avanzada y Rutas", "minutes": 10},
	{"id": "secret_alcove", "name": "Zona Secreta y Misión Lateral", "minutes": 9},
	{"id": "special_encounter", "name": "Encuentro Especial / Mecanismo", "minutes": 8},
	{"id": "sanctuary", "name": "Preparación para el Guardián", "minutes": 4},
	{"id": "climax", "name": "Arena / Enfrentamiento del Sector", "minutes": 8},
]

const BIOME_HAZARD_PROFILES := {
	"forest": {"name": "Esporas Venenosas y Raíces", "difficulty_shift": 0.0, "coord_bonus": 0.05},
	"tides": {"name": "Corrientes y Descargas Hidráulicas", "difficulty_shift": 0.15, "coord_bonus": 0.12},
	"mines": {"name": "Derrumbes y Gas Subterráneo", "difficulty_shift": 0.25, "coord_bonus": 0.18},
	"hospital": {"name": "Alucinaciones y Trampas Clínicas", "difficulty_shift": 0.35, "coord_bonus": 0.25},
	"crimson": {"name": "Barreras Láser y Sobrecarga", "difficulty_shift": 0.45, "coord_bonus": 0.32},
	"graveyard": {"name": "Bruma Espectral y Fosas", "difficulty_shift": 0.55, "coord_bonus": 0.38},
	"cathedral": {"name": "Sellos Consagrados en Formación", "difficulty_shift": 0.65, "coord_bonus": 0.45},
	"ice": {"name": "Suelo Resbaladizo y Ventisca", "difficulty_shift": 0.78, "coord_bonus": 0.52},
	"ruins": {"name": "Fuego de Artillería y Escombros", "difficulty_shift": 0.90, "coord_bonus": 0.60},
	"citadel": {"name": "Vigilancia Táctica del Bucle", "difficulty_shift": 1.05, "coord_bonus": 0.72},
	"archive": {"name": "Ecos Sónicos Persistentes", "difficulty_shift": 0.85, "coord_bonus": 0.65},
	"sanatorium": {"name": "Contención Bio-Riesgo Extrema", "difficulty_shift": 0.95, "coord_bonus": 0.72},
	"train": {"name": "Inercia Ferroviaria Sin Freno", "difficulty_shift": 1.05, "coord_bonus": 0.78},
	"garden": {"name": "Espejismos de Memoria", "difficulty_shift": 1.15, "coord_bonus": 0.84},
	"cosmic": {"name": "Distorsión Gravitatoria del Umbral", "difficulty_shift": 1.30, "coord_bonus": 0.95},
}


static func build_level_plan(lvl: DataModels.LevelData, map_data: DataModels.MapData = null) -> Dictionary:
	var biome := lvl.biome if lvl != null else "forest"
	var world_num := map_data.number if map_data != null else 1
	var is_secret := map_data != null and map_data.secret
	var lvl_num := lvl.level_number if lvl != null else 1
	var is_boss := lvl != null and lvl.boss_level

	var bprof: Dictionary = BIOME_HAZARD_PROFILES.get(biome, BIOME_HAZARD_PROFILES["forest"])
	var world_progress := float(world_num) + float(lvl_num) * 0.05 + (2.0 if is_secret else 0.0)
	var sector_count := 3 if is_boss else (9 if is_secret else clampi(9 + (lvl_num % 4), 9, 12))
	var width_tiles := 44 if is_boss else (176 if is_secret else (204 + (lvl_num % 4) * 12)) # 13,056px - 15,360px main stages
	var puzzle_seals := 0 if is_boss else (1 if lvl_num <= 5 else (2 if lvl_num <= 12 else 3))
	if lvl != null and lvl.id == "map_1_lvl1":
		puzzle_seals = 2

	var phases: Array[Dictionary] = []
	var total_minutes := 0
	for i in range(mini(sector_count, PHASE_BLUEPRINT.size())):
		var p: Dictionary = PHASE_BLUEPRINT[i]
		total_minutes += int(p["minutes"])
		phases.append(p.duplicate())

	return {
		"level_id": lvl.id if lvl != null else "map_1_lvl1",
		"biome": biome,
		"world_number": world_num,
		"is_secret": is_secret,
		"is_boss": is_boss,
		"planned_duration_minutes": total_minutes,
		"planned_duration_seconds": total_minutes * 60,
		"arena_width_tiles": width_tiles,
		"arena_height_tiles": LevelNavigationValidator.STAGE_HEIGHT_TILES,
		"sector_count": sector_count,
		"puzzle_seals_required": puzzle_seals,
		"hazard_name": str(bprof["name"]),
		"difficulty_index": roundf((world_progress + float(bprof["difficulty_shift"])) * 100.0) / 100.0,
		"ai_coordination": clampf(float(bprof["coord_bonus"]) + float(lvl_num) * 0.012, 0.05, 1.0),
		"ice_friction_enabled": biome == "ice",
		"phases": phases,
	}


static func estimate_telemetry_summary(observed_test_seconds: float, traversed_sectors: int, total_sectors: int, breakdown: Dictionary = {}) -> Dictionary:
	return {
		"planned_minutes": TARGET_CAMPAIGN_MINUTES,
		"planned_seconds": TARGET_CAMPAIGN_MINUTES * 60,
		"observed_test_seconds": snappedf(observed_test_seconds, 0.01),
		"traversed_sectors": traversed_sectors,
		"total_sectors": total_sectors,
		"breakdown": breakdown.duplicate(),
	}
