class_name DataModels
extends RefCounted

## Typed data models for maps, levels, bosses, enemies, items, skills,
## achievements, dialogues, and endings.


class MapData extends Resource:
	var id: String = ""
	var number: int = 1
	var name: String = ""
	var theme: String = ""
	var description: String = ""
	var boss_id: String = ""
	var boss_name: String = ""
	var secret: bool = false
	var unlock_condition: String = ""
	var total_levels: int = 20
	var biome: String = "forest"
	var tint: Color = Color.WHITE
	var ambient_light: Color = Color.WHITE
	var background: String = ""
	var tileset: String = ""
	var music: String = ""
	var ambient: String = ""

	static func from_dict(d: Dictionary) -> MapData:
		var m := MapData.new()
		m.id = str(d.get("id", ""))
		m.number = int(d.get("number", 1))
		m.name = str(d.get("name", ""))
		m.theme = str(d.get("theme", ""))
		m.description = str(d.get("description", ""))
		m.boss_id = str(d.get("boss_id", ""))
		m.boss_name = str(d.get("boss_name", ""))
		m.secret = bool(d.get("secret", false))
		m.unlock_condition = str(d.get("unlock_condition", ""))
		m.total_levels = int(d.get("total_levels", 20))
		m.biome = str(d.get("biome", "forest"))
		m.tint = Color.html(str(d.get("tint", "#2d4a36")))
		m.ambient_light = Color.html(str(d.get("ambient_light", "#ffffff")))
		m.background = str(d.get("background", ""))
		m.tileset = str(d.get("tileset", ""))
		m.music = str(d.get("music", ""))
		m.ambient = str(d.get("ambient", ""))
		return m


class LevelData extends Resource:
	var id: String = ""
	var map_id: String = ""
	var level_number: int = 1
	var name: String = ""
	var objective: String = ""
	var biome: String = "forest"
	var layout_preset: String = "forest_bridge"
	var difficulty: float = 1.0
	var enemy_count: int = 2
	var enemy_speed: float = 100.0
	var enemy_types: PackedStringArray = PackedStringArray()
	var collectible_count: int = 3
	var par_time_seconds: int = 60
	var reward_exp: int = 100
	var boss_level: bool = false
	var boss_id: String = ""
	var has_secret_room: bool = false
	var secret_room_id: String = ""
	var note_id: String = ""
	var special_item_id: String = ""
	var decision_id: String = ""
	var has_hidden_terminal: bool = false
	var has_morgue_door: bool = false
	var is_time_trial: bool = false
	var platform_seed: int = 101

	static func from_dict(d: Dictionary) -> LevelData:
		var l := LevelData.new()
		l.id = str(d.get("id", ""))
		l.map_id = str(d.get("map_id", ""))
		l.level_number = int(d.get("level_number", 1))
		l.name = str(d.get("name", ""))
		l.objective = str(d.get("objective", ""))
		l.biome = str(d.get("biome", "forest"))
		l.layout_preset = str(d.get("layout_preset", "forest_bridge"))
		l.difficulty = float(d.get("difficulty", 1.0))
		l.enemy_count = int(d.get("enemy_count", 2))
		l.enemy_speed = float(d.get("enemy_speed", 100.0))
		for t in d.get("enemy_types", ["scout"]):
			l.enemy_types.append(str(t))
		l.collectible_count = int(d.get("collectible_count", 3))
		l.par_time_seconds = int(d.get("par_time_seconds", 60))
		l.reward_exp = int(d.get("reward_exp", 100))
		l.boss_level = bool(d.get("boss_level", false))
		l.boss_id = str(d.get("boss_id", ""))
		l.has_secret_room = bool(d.get("has_secret_room", false))
		l.secret_room_id = str(d.get("secret_room_id", ""))
		l.note_id = str(d.get("note_id", ""))
		l.special_item_id = str(d.get("special_item_id", ""))
		l.decision_id = str(d.get("decision_id", ""))
		l.has_hidden_terminal = bool(d.get("has_hidden_terminal", false))
		l.has_morgue_door = bool(d.get("has_morgue_door", false))
		l.is_time_trial = bool(d.get("is_time_trial", false))
		l.platform_seed = int(d.get("platform_seed", 101))
		return l


class BossData extends Resource:
	var id: String = ""
	var name: String = ""
	var title: String = ""
	var map_id: String = ""
	var max_health: int = 500
	var reward_item_id: String = ""
	var reward_exp: int = 500
	var sprite: String = ""
	var patterns: PackedStringArray = PackedStringArray()

	static func from_dict(d: Dictionary) -> BossData:
		var b := BossData.new()
		b.id = str(d.get("id", ""))
		b.name = str(d.get("name", ""))
		b.title = str(d.get("title", ""))
		b.map_id = str(d.get("map_id", ""))
		b.max_health = int(d.get("max_health", 500))
		b.reward_item_id = str(d.get("reward_item_id", ""))
		b.reward_exp = int(d.get("reward_exp", 500))
		b.sprite = str(d.get("sprite", ""))
		for p in d.get("patterns", []):
			b.patterns.append(str(p))
		return b


class EnemyData extends Resource:
	var id: String = "scout"
	var max_health: int = 35
	var speed: float = 110.0
	var damage: int = 12
	var sprite: String = "res://assets/images/enemies/enemy_scout.png"
	var shoots: bool = false


class ItemData extends Resource:
	var id: String = ""
	var name: String = ""
	var description: String = ""
	var rarity: String = "COMMON"
	var type: String = "WEAPON"
	var damage: int = 0
	var defense: int = 0
	var speed_bonus: int = 0
	var heal_amount: int = 0
	var special_ability: String = ""
	var icon: String = ""
	var tint: Color = Color.WHITE

	static func from_dict(d: Dictionary) -> ItemData:
		var it := ItemData.new()
		it.id = str(d.get("id", ""))
		it.name = str(d.get("name", ""))
		it.description = str(d.get("description", ""))
		it.rarity = str(d.get("rarity", "COMMON"))
		it.type = str(d.get("type", "WEAPON"))
		it.damage = int(d.get("damage", 0))
		it.defense = int(d.get("defense", 0))
		it.speed_bonus = int(d.get("speed_bonus", 0))
		it.heal_amount = int(d.get("heal_amount", 0))
		it.special_ability = str(d.get("special_ability", ""))
		it.icon = str(d.get("icon", ""))
		it.tint = Color.html(str(d.get("tint", "#ffffff")))
		return it


class SkillData extends Resource:
	var id: String = ""
	var name: String = ""
	var description: String = ""
	var branch: String = "SURVIVAL"
	var branch_label: String = ""
	var tier: int = 1
	var cost: int = 1
	var required: String = ""
	var required_level: int = 1
	var effect_type: String = ""
	var effect_value: float = 0.0
	var synergy_styles: Array[String] = []
	var col: int = 0
	var row: int = 0

	static func from_dict(d: Dictionary) -> SkillData:
		var s := SkillData.new()
		s.id = str(d.get("id", ""))
		s.name = str(d.get("name", ""))
		s.description = str(d.get("description", ""))
		s.branch = str(d.get("branch", "SURVIVAL"))
		s.branch_label = str(d.get("branch_label", s.branch))
		s.tier = int(d.get("tier", 1))
		s.cost = int(d.get("cost", 1))
		s.required = str(d.get("required", ""))
		s.required_level = maxi(1, int(d.get("required_level", 1)))
		s.effect_type = str(d.get("effect_type", ""))
		s.effect_value = float(d.get("effect_value", 0.0))
		s.col = int(d.get("col", 0))
		s.row = int(d.get("row", 0))
		for st in d.get("synergy_styles", []):
			s.synergy_styles.append(str(st))
		return s


class AchievementData extends Resource:
	var id: String = ""
	var title: String = ""
	var description: String = ""
	var category: String = "STORY"
	var secret: bool = false
	var target: int = 1
	var reward_exp: int = 100
	var reward_points: int = 1

	static func from_dict(d: Dictionary) -> AchievementData:
		var a := AchievementData.new()
		a.id = str(d.get("id", ""))
		a.title = str(d.get("title", ""))
		a.description = str(d.get("description", ""))
		a.category = str(d.get("category", "STORY"))
		a.secret = bool(d.get("secret", false))
		a.target = int(d.get("target", 1))
		a.reward_exp = int(d.get("reward_exp", 100))
		a.reward_points = int(d.get("reward_points", 1))
		return a


class DialogueData extends Resource:
	var id: String = ""
	var title: String = ""
	var background: String = ""
	var music: String = ""
	var lines: Array[Dictionary] = []

	static func from_dict(d: Dictionary) -> DialogueData:
		var dlg := DialogueData.new()
		dlg.id = str(d.get("id", ""))
		dlg.title = str(d.get("title", ""))
		dlg.background = str(d.get("background", ""))
		dlg.music = str(d.get("music", ""))
		for line in d.get("lines", []):
			if line is Dictionary:
				dlg.lines.append(line)
		return dlg


class EndingData extends Resource:
	var id: String = ""
	var title: String = ""
	var category: String = ""
	var cutscene_id: String = ""
	var description: String = ""

	static func from_dict(d: Dictionary) -> EndingData:
		var e := EndingData.new()
		e.id = str(d.get("id", ""))
		e.title = str(d.get("title", ""))
		e.category = str(d.get("category", ""))
		e.cutscene_id = str(d.get("cutscene_id", ""))
		e.description = str(d.get("description", ""))
		return e
