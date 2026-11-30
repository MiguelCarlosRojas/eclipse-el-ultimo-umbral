extends Node

const SecretMapEvaluatorScript := preload("res://scripts/progression/secret_map_evaluator.gd")

## Manages Maps (10 main + 5 secret), Levels (225), Bosses (15),
## XP/Leveling, 4-branch Skill Tree (16 skills), Inventory/Equipment, and Achievements (20).

signal progression_changed
signal inventory_changed
signal skills_changed
signal maps_changed
signal secret_map_discovered(map_data: DataModels.MapData)
signal achievement_unlocked(achievement: DataModels.AchievementData)

var maps: Array[DataModels.MapData] = []
var maps_by_id: Dictionary = {}
var levels: Array[DataModels.LevelData] = []
var levels_by_id: Dictionary = {}
var levels_by_map: Dictionary = {}
var bosses_by_id: Dictionary = {}
var items_by_id: Dictionary = {}
var item_order: Array[String] = []
var skills: Array[DataModels.SkillData] = []
var skills_by_id: Dictionary = {}
var achievements: Array[DataModels.AchievementData] = []
var achievements_by_id: Dictionary = {}

# Dynamic saveable state
var level: int = 1
var current_exp: int = 0
var exp_to_next: int = 250
var total_exp_earned: int = 0
var available_skill_points: int = 0
var total_skill_points_earned: int = 0

var unlocked_skills: Dictionary = {}
var _skill_effect_sums: Dictionary = {}
var inventory_counts: Dictionary = {}
var equipped_weapon_id: String = "weapon_rusty_blade"
var equipped_armor_id: String = "armor_cloth_jacket"

var map_states: Dictionary = {}
var discovered_secret_maps: Dictionary = {}
var level_states: Dictionary = {}
var defeated_bosses: Dictionary = {}
var achievement_states: Dictionary = {}
var hospital_terminal_activated: bool = false
var morgue_door_opened: bool = false
var crimson_trial_cleared: bool = false
var current_level_id: String = "map_1_lvl1"
var play_time_seconds: float = 0.0
var enemies_defeated_total: int = 0
var checkpoint_state: Dictionary = {}


func _ready() -> void:
	_load_static_data()
	reset_all()


func _load_static_data() -> void:
	var m_json: Variant = DataLoader.load_json("res://data/maps/maps.json")
	if m_json is Dictionary:
		for d in m_json.get("maps", []):
			var m := DataModels.MapData.from_dict(d)
			maps.append(m)
			maps_by_id[m.id] = m
			levels_by_map[m.id] = []
	DataLoader.validate_unique_ids(maps, "maps")

	var l_json: Variant = DataLoader.load_json("res://data/levels/levels.json")
	if l_json is Dictionary:
		for d in l_json.get("levels", []):
			var l := DataModels.LevelData.from_dict(d)
			levels.append(l)
			levels_by_id[l.id] = l
			if levels_by_map.has(l.map_id):
				levels_by_map[l.map_id].append(l)
	DataLoader.validate_unique_ids(levels, "levels")

	var b_json: Variant = DataLoader.load_json("res://data/bosses/bosses.json")
	if b_json is Dictionary:
		for d in b_json.get("bosses", []):
			var b := DataModels.BossData.from_dict(d)
			bosses_by_id[b.id] = b

	var i_json: Variant = DataLoader.load_json("res://data/items/items.json")
	if i_json is Dictionary:
		for d in i_json.get("items", []):
			var it := DataModels.ItemData.from_dict(d)
			items_by_id[it.id] = it
			item_order.append(it.id)

	var s_json: Variant = DataLoader.load_json("res://data/skills/skills.json")
	if s_json is Dictionary:
		for d in s_json.get("skills", []):
			var sk := DataModels.SkillData.from_dict(d)
			skills.append(sk)
			skills_by_id[sk.id] = sk

	var a_json: Variant = DataLoader.load_json("res://data/achievements/achievements.json")
	if a_json is Dictionary:
		for d in a_json.get("achievements", []):
			var ac := DataModels.AchievementData.from_dict(d)
			achievements.append(ac)
			achievements_by_id[ac.id] = ac


func reset_all() -> void:
	level = 1
	current_exp = 0
	exp_to_next = calculate_exp_for_level(1)
	total_exp_earned = 0
	available_skill_points = 0
	total_skill_points_earned = 0
	unlocked_skills.clear()
	_skill_effect_sums.clear()
	inventory_counts.clear()
	defeated_bosses.clear()
	hospital_terminal_activated = false
	morgue_door_opened = false
	crimson_trial_cleared = false
	current_level_id = "map_1_lvl1"
	play_time_seconds = 0.0
	enemies_defeated_total = 0
	checkpoint_state.clear()

	# Clean initial campaign start: systems unlock strictly through real discovery
	equipped_weapon_id = ""
	equipped_armor_id = ""
	if has_node("/root/UnlockManager"):
		get_node("/root/UnlockManager").reset_all()
	if has_node("/root/QuestManager"):
		get_node("/root/QuestManager").reset_all()

	map_states.clear()
	discovered_secret_maps.clear()
	for m in maps:
		map_states[m.id] = {
			"unlocked": (not m.secret and m.number == 1),
			"discovered": (not m.secret),
			"completed_levels": 0,
		}

	level_states.clear()
	for l in levels:
		var is_first := (l.map_id == "map_1" and l.level_number == 1)
		level_states[l.id] = {
			"state": "AVAILABLE" if is_first else "LOCKED",
			"stars": 0,
			"best_time": 9999,
			"best_score": 0,
		}

	achievement_states.clear()
	for a in achievements:
		achievement_states[a.id] = {"progress": 0, "unlocked": false}

	progression_changed.emit()
	inventory_changed.emit()
	skills_changed.emit()
	maps_changed.emit()


static func calculate_exp_for_level(lvl: int) -> int:
	return 200 + (lvl * 80) + int(pow(float(lvl), 1.6) * 20.0)


func add_exp(amount: int) -> int:
	if amount <= 0:
		return 0
	var mult := 1.0 + get_skill_effect("exp_mult_add")
	var final_xp := int(round(float(amount) * mult))
	current_exp += final_xp
	total_exp_earned += final_xp
	var gained := 0
	while current_exp >= exp_to_next:
		current_exp -= exp_to_next
		level += 1
		gained += 1
		exp_to_next = calculate_exp_for_level(level)
		available_skill_points += 2
		total_skill_points_earned += 2
		NotificationManager.post(
			"¡SUBIDA DE NIVEL!",
			"Nivel %d alcanzado (+2 Puntos de Habilidad)" % level,
			NotificationManager.Category.SKILL,
			true
		)
	if available_skill_points > 0 and has_node("/root/UnlockManager"):
		get_node("/root/UnlockManager").unlock_system(
			"skills",
			"¡Árbol de Habilidades Desbloqueado!",
			"Obtuviste tu primer punto de habilidad. Accede con [%s] o desde el menú." % InputManager.get_key_label(&"open_skills")
		)
	progression_changed.emit()
	skills_changed.emit()
	return gained


# --- INVENTORY & EQUIPMENT ---
func add_item(item_id: String, count: int = 1, silent: bool = false) -> void:
	if not items_by_id.has(item_id):
		return
	var is_new := not inventory_counts.has(item_id)
	inventory_counts[item_id] = int(inventory_counts.get(item_id, 0)) + count
	var it: DataModels.ItemData = items_by_id[item_id]
	if has_node("/root/UnlockManager"):
		var um := get_node("/root/UnlockManager")
		if not silent:
			um.unlock_system(
				"inventory",
				"¡Inventario Desbloqueado!",
				"Recogiste «%s». Ahora puedes gestionar tus objetos con [%s] o en el menú." % [it.name, InputManager.get_key_label(&"open_inventory")]
			)
		if it.type == "WEAPON":
			um.discover_weapon(it, silent)
	if not silent and is_new:
		var cat := NotificationManager.Category.ITEM
		if it.type == "ARMOR":
			cat = NotificationManager.Category.OUTFIT
			NotificationManager.post("Nueva ropa adquirida", it.name, cat)
		elif it.type == "WEAPON":
			if equipped_weapon_id.is_empty() and CombatStyleRegistry.is_weapon_compatible(item_id, SaveManager.selected_character_id):
				equipped_weapon_id = item_id
		elif it.type in ["RELIC", "KEY", "SPECIAL"]:
			NotificationManager.post("Objeto extraño encontrado", it.name, NotificationManager.Category.SECRET)
		else:
			NotificationManager.post("Objeto adquirido", it.name, cat)
	report_achievement_progress("ach_collector", inventory_counts.size(), true)
	check_secret_map_unlocks()
	if has_node("/root/QuestManager"):
		get_node("/root/QuestManager").sync_with_progression()
	inventory_changed.emit()


func get_item_count(item_id: String) -> int:
	return int(inventory_counts.get(item_id, 0))


func has_item(item_id: String) -> bool:
	return get_item_count(item_id) > 0


func get_active_style() -> Dictionary:
	return CombatStyleRegistry.get_style(SaveManager.selected_character_id)


func is_weapon_compatible_with_style(weapon_id: String, style_id: String = "") -> bool:
	var sid := style_id if not style_id.is_empty() else SaveManager.selected_character_id
	return CombatStyleRegistry.is_weapon_compatible(weapon_id, sid)


func equip_item(item_id: String, silent: bool = false) -> bool:
	if not has_item(item_id) or not items_by_id.has(item_id):
		return false
	var it: DataModels.ItemData = items_by_id[item_id]
	if it.type == "WEAPON":
		if not is_weapon_compatible_with_style(item_id):
			if not silent:
				var st := get_active_style()
				NotificationManager.post(
					"Incompatibilidad de Estilo",
					"El estilo %s no puede equipar «%s»." % [str(st.get("name", "Actual")), it.name],
					NotificationManager.Category.ITEM
				)
			return false
		equipped_weapon_id = item_id
		if not silent:
			NotificationManager.post("Arma equipada", it.name, NotificationManager.Category.ITEM)
		inventory_changed.emit()
		return true
	elif it.type == "ARMOR":
		equipped_armor_id = item_id
		if not silent:
			NotificationManager.post("Cambio de ropa exitoso", it.name, NotificationManager.Category.OUTFIT)
		inventory_changed.emit()
		return true
	return false


func unequip_slot(slot_type: String) -> void:
	if slot_type == "WEAPON":
		equipped_weapon_id = ""
	elif slot_type == "ARMOR":
		equipped_armor_id = ""
	inventory_changed.emit()


func consume_item(item_id: String) -> int:
	if not has_item(item_id) or not items_by_id.has(item_id):
		return 0
	var it: DataModels.ItemData = items_by_id[item_id]
	if it.type != "CONSUMABLE":
		return 0
	var left := get_item_count(item_id) - 1
	if left <= 0:
		inventory_counts.erase(item_id)
	else:
		inventory_counts[item_id] = left
	inventory_changed.emit()
	var heal := float(it.heal_amount)
	var mult := 1.0 + get_skill_effect("heal_mult_pct")
	return int(round(heal * mult))


func get_first_consumable_id() -> String:
	for item_id: String in inventory_counts.keys():
		if items_by_id.has(item_id) and items_by_id[item_id].type == "CONSUMABLE":
			return item_id
	return ""


func get_equipped_weapon() -> DataModels.ItemData:
	return items_by_id.get(equipped_weapon_id, null)


func get_equipped_armor() -> DataModels.ItemData:
	return items_by_id.get(equipped_armor_id, null)


func get_total_damage() -> int:
	var dmg := 10
	var w := get_equipped_weapon()
	var a := get_equipped_armor()
	if w != null:
		dmg = w.damage
	if a != null:
		dmg += a.damage
	dmg += int(round(get_skill_effect("damage_flat")))
	if has_skill("sup_3") and NarrativeManager.get_alive_allies_count() > 0:
		dmg = int(round(dmg * 1.15))
	return dmg


func get_total_defense() -> int:
	var def := 4 + int(get_active_style().get("bonus_defense", 0))
	var w := get_equipped_weapon()
	var a := get_equipped_armor()
	if w != null:
		def += w.defense
	if a != null:
		def += a.defense
	def += int(round(get_skill_effect("defense_flat")))
	return def


func get_total_speed_bonus() -> float:
	var sp := 0.0
	var w := get_equipped_weapon()
	var a := get_equipped_armor()
	if w != null:
		sp += float(w.speed_bonus)
	if a != null:
		sp += float(a.speed_bonus)
	sp += get_skill_effect("speed_flat")
	return sp


# --- SKILLS ---
func has_skill(skill_id: String) -> bool:
	return bool(unlocked_skills.get(skill_id, false))


func _rebuild_skill_effects() -> void:
	_skill_effect_sums.clear()
	var active_style := CombatStyleRegistry.normalize_style_id(SaveManager.selected_character_id)
	for sid: String in unlocked_skills.keys():
		if not bool(unlocked_skills[sid]):
			continue
		var sk: DataModels.SkillData = skills_by_id.get(sid, null)
		if sk == null or sk.effect_type.is_empty():
			continue
		var val := sk.effect_value
		# Style Synergy Bonus (+15% bonus when talent harmonizes with active Combat Style)
		if active_style in sk.synergy_styles:
			val *= 1.15
		_skill_effect_sums[sk.effect_type] = float(_skill_effect_sums.get(sk.effect_type, 0.0)) + val


func get_skill_effect(effect_type: String) -> float:
	if _skill_effect_sums.is_empty() and not unlocked_skills.is_empty():
		_rebuild_skill_effects()
	return float(_skill_effect_sums.get(effect_type, 0.0))


func can_unlock_skill(skill_id: String) -> bool:
	if not skills_by_id.has(skill_id) or has_skill(skill_id):
		return false
	var sk: DataModels.SkillData = skills_by_id[skill_id]
	if level < sk.required_level:
		return false
	if available_skill_points < sk.cost:
		return false
	if not sk.required.is_empty() and not has_skill(sk.required):
		return false
	return true


func unlock_skill(skill_id: String) -> bool:
	if not can_unlock_skill(skill_id):
		return false
	var sk: DataModels.SkillData = skills_by_id[skill_id]
	unlocked_skills[skill_id] = true
	available_skill_points -= sk.cost
	_rebuild_skill_effects()
	NotificationManager.post("Nuevo talento adquirido", sk.name, NotificationManager.Category.SKILL)

	var branch_counts := {}
	for s in skills:
		if has_skill(s.id):
			branch_counts[s.branch] = int(branch_counts.get(s.branch, 0)) + 1
	for b_k: String in branch_counts.keys():
		if int(branch_counts[b_k]) >= 4:
			report_achievement_progress("ach_skill_master", 4, true)
	skills_changed.emit()
	return true


func get_bonus_max_health() -> int:
	return int(round(get_skill_effect("max_hp_flat")))


func get_damage_reduction_multiplier() -> float:
	var skill_red := clampf(get_skill_effect("damage_reduction_pct"), 0.0, 0.60)
	var style_red := clampf(float(get_active_style().get("damage_reduction", 0.0)), 0.0, 0.50)
	return (1.0 - skill_red) * (1.0 - style_red)


func get_crit_chance() -> float:
	return clampf(0.05 + get_skill_effect("crit_chance_add") + float(get_active_style().get("crit_bonus", 0.0)), 0.0, 0.90)


func get_crit_damage_multiplier() -> float:
	return 2.0 + get_skill_effect("crit_damage_add")


func get_jump_multiplier() -> float:
	var base := 1.15 if has_skill("exp_3") else 1.0
	return base * float(get_active_style().get("jump_mult", 1.0))


func are_all_skills_unlocked() -> bool:
	return unlocked_skills.size() >= skills.size()


# --- MAPS & LEVELS ---
func is_map_unlocked(map_id: String) -> bool:
	return bool(map_states.get(map_id, {}).get("unlocked", false))


func is_secret_map_discovered(map_id: String) -> bool:
	var m: DataModels.MapData = maps_by_id.get(map_id, null)
	if m == null:
		return false
	if not m.secret:
		return true
	return bool(discovered_secret_maps.get(map_id, false)) or bool(map_states.get(map_id, {}).get("discovered", false))


func get_discovered_secret_maps_count() -> int:
	var cnt := 0
	for m in maps:
		if m.secret and is_secret_map_discovered(m.id):
			cnt += 1
	return cnt


func is_level_unlocked(level_id: String) -> bool:
	var st: String = str(level_states.get(level_id, {}).get("state", "LOCKED"))
	return st != "LOCKED"


func get_level_state(level_id: String) -> Dictionary:
	return level_states.get(level_id, {"state": "LOCKED", "stars": 0, "best_time": 9999, "best_score": 0})


func complete_level(level_id: String, stars: int, elapsed_sec: int, score: int, enemies_defeated: int) -> void:
	if not levels_by_id.has(level_id):
		return
	var lvl: DataModels.LevelData = levels_by_id[level_id]
	var st: Dictionary = level_states.get(level_id, {"state": "AVAILABLE", "stars": 0, "best_time": 9999, "best_score": 0})
	var was_completed := str(st["state"]) in ["COMPLETED", "MASTERED"]
	st["state"] = "MASTERED" if stars >= 3 else "COMPLETED"
	st["stars"] = maxi(int(st["stars"]), stars)
	st["best_time"] = mini(int(st["best_time"]), elapsed_sec)
	st["best_score"] = maxi(int(st["best_score"]), score)
	level_states[level_id] = st

	# Unlock next level in same map
	var next_id := "%s_lvl%d" % [lvl.map_id, lvl.level_number + 1]
	if levels_by_id.has(next_id):
		var next_st: Dictionary = level_states[next_id]
		if str(next_st["state"]) == "LOCKED":
			next_st["state"] = "AVAILABLE"
			level_states[next_id] = next_st
			NotificationManager.post("Nuevo nivel disponible", levels_by_id[next_id].name, NotificationManager.Category.LEVEL_MAP)

	# Recount map completion
	var map_completed_count := 0
	for ml: DataModels.LevelData in levels_by_map.get(lvl.map_id, []):
		var mst := str(level_states.get(ml.id, {}).get("state", "LOCKED"))
		if mst in ["COMPLETED", "MASTERED"]:
			map_completed_count += 1
	map_states[lvl.map_id]["completed_levels"] = map_completed_count

	var map_data: DataModels.MapData = maps_by_id[lvl.map_id]
	if map_completed_count >= map_data.total_levels and not was_completed:
		NotificationManager.post("¡Mapa completado!", map_data.name, NotificationManager.Category.LEVEL_MAP, true)

	# Unlock next main map when level 20 completed
	if not map_data.secret and lvl.level_number >= map_data.total_levels:
		var next_map_id := "map_%d" % (map_data.number + 1)
		if map_states.has(next_map_id) and not bool(map_states[next_map_id]["unlocked"]):
			map_states[next_map_id]["unlocked"] = true
			var next_lvl1 := "%s_lvl1" % next_map_id
			if level_states.has(next_lvl1) and str(level_states[next_lvl1]["state"]) == "LOCKED":
				level_states[next_lvl1]["state"] = "AVAILABLE"
			NotificationManager.post("¡Nuevo mapa desbloqueado!", maps_by_id[next_map_id].name, NotificationManager.Category.LEVEL_MAP, true)

	if lvl.is_time_trial and elapsed_sec <= lvl.par_time_seconds:
		crimson_trial_cleared = true

	# Grant XP & achievement progress
	enemies_defeated_total += enemies_defeated
	unlock_achievement("ach_first_step")
	add_exp(lvl.reward_exp)
	report_achievement_progress("ach_combat_master", enemies_defeated, false)
	_update_map_achievements()
	check_secret_map_unlocks()
	if has_node("/root/QuestManager"):
		get_node("/root/QuestManager").sync_with_progression()
	checkpoint_state.clear()
	current_level_id = next_id if levels_by_id.has(next_id) else level_id
	if has_node("/root/UnlockManager"):
		get_node("/root/UnlockManager").unlock_system("maps", "Atlas Cartográfico", "Progreso de mapa registrado.", true)
	if has_node("/root/QuestManager"):
		get_node("/root/QuestManager").sync_with_progression()

	maps_changed.emit()
	progression_changed.emit()
	SaveManager.save_game()


func record_boss_defeated(boss_id: String) -> void:
	if boss_id.is_empty():
		return
	var first_time := not bool(defeated_bosses.get(boss_id, false))
	defeated_bosses[boss_id] = true
	var b: DataModels.BossData = bosses_by_id.get(boss_id, null)
	if b != null:
		NotificationManager.post("¡Jefe derrotado!", b.name, NotificationManager.Category.ACHIEVEMENT, true)
		if not b.reward_item_id.is_empty():
			add_item(b.reward_item_id, 1, false)
		if has_node("/root/WeaponManager"):
			var sig_w := str(get_node("/root/WeaponManager").get_world_weapon_id(b.map_id))
			if not sig_w.is_empty() and sig_w != b.reward_item_id and not has_item(sig_w):
				add_item(sig_w, 1, false)
		if first_time:
			add_exp(b.reward_exp)

	if boss_id == "boss_1":
		unlock_achievement("ach_first_boss")
	var main_defeated := 0
	var secret_defeated := 0
	for k: String in defeated_bosses.keys():
		if bool(defeated_bosses[k]):
			if k.begins_with("secret_boss_"):
				secret_defeated += 1
			else:
				main_defeated += 1
	report_achievement_progress("ach_boss_slayer", main_defeated, true)
	report_achievement_progress("ach_secret_boss_hunter", secret_defeated, true)

	# Rescue family milestones tied to late bosses/citadel if not already resolved by decisions
	if boss_id == "boss_9":
		NarrativeManager.set_mother_rescued(true)
		unlock_achievement("ach_rescue_mother")
	elif boss_id == "boss_10":
		NarrativeManager.set_partner_rescued(true)
		unlock_achievement("ach_rescue_partner")

	check_secret_map_unlocks()
	if has_node("/root/QuestManager"):
		get_node("/root/QuestManager").sync_with_progression()


func _update_map_achievements() -> void:
	var completed_main_maps := 0
	for i in range(1, 11):
		var mid := "map_%d" % i
		if int(map_states.get(mid, {}).get("completed_levels", 0)) >= 20:
			completed_main_maps += 1
	report_achievement_progress("ach_explorer", mini(5, completed_main_maps), true)
	report_achievement_progress("ach_all_maps", completed_main_maps, true)


func check_secret_map_unlocks() -> void:
	var unlocked_now: Array[String] = SecretMapEvaluatorScript.evaluate_new_secrets(self, NarrativeManager)
	for sec_id in unlocked_now:
		_unlock_secret_map(sec_id)


func _unlock_secret_map(secret_map_id: String, silent: bool = false) -> void:
	if not maps_by_id.has(secret_map_id):
		return
	var newly_discovered := not bool(discovered_secret_maps.get(secret_map_id, false))
	discovered_secret_maps[secret_map_id] = true
	if not map_states.has(secret_map_id):
		map_states[secret_map_id] = {"unlocked": true, "discovered": true, "completed_levels": 0}
	map_states[secret_map_id]["unlocked"] = true
	map_states[secret_map_id]["discovered"] = true
	var lvl1 := "%s_lvl1" % secret_map_id
	if level_states.has(lvl1) and str(level_states[lvl1]["state"]) == "LOCKED":
		level_states[lvl1]["state"] = "AVAILABLE"
	var m: DataModels.MapData = maps_by_id[secret_map_id]
	if newly_discovered and not silent:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("res://assets/audio/sound_effects/secret_unlock.wav")
		if has_node("/root/GameManager"):
			get_node("/root/GameManager").show_secret_map_discovery_cinematic(m)
		NotificationManager.post("¡MUNDO SECRETO DESCUBIERTO!", "%s — %s" % [m.name, m.theme], NotificationManager.Category.SECRET, true)
		secret_map_discovered.emit(m)
	var unlocked_secrets := 0
	for i in range(1, 6):
		if is_map_unlocked("secret_%d" % i):
			unlocked_secrets += 1
	report_achievement_progress("ach_all_secrets", unlocked_secrets, true)
	maps_changed.emit()
	if newly_discovered and not silent and has_node("/root/SaveManager"):
		var sm := get_node("/root/SaveManager")
		if not str(sm.current_profile_id).is_empty():
			sm.save_game()


# --- ACHIEVEMENTS ---
func unlock_achievement(ach_id: String) -> void:
	var a: DataModels.AchievementData = achievements_by_id.get(ach_id, null)
	if a == null:
		return
	report_achievement_progress(ach_id, a.target, true)


func report_achievement_progress(ach_id: String, value: int, absolute: bool = false) -> void:
	if not achievements_by_id.has(ach_id):
		return
	var a: DataModels.AchievementData = achievements_by_id[ach_id]
	var st: Dictionary = achievement_states.get(ach_id, {"progress": 0, "unlocked": false})
	if bool(st["unlocked"]):
		return
	var next_prog := value if absolute else (int(st["progress"]) + value)
	st["progress"] = mini(a.target, next_prog)
	if int(st["progress"]) >= a.target:
		st["unlocked"] = true
		achievement_states[ach_id] = st
		NotificationManager.post("Nuevo logro desbloqueado", a.title, NotificationManager.Category.ACHIEVEMENT, true)
		available_skill_points += a.reward_points
		total_skill_points_earned += a.reward_points
		add_exp(a.reward_exp)
		if has_node("/root/UnlockManager"):
			var um := get_node("/root/UnlockManager")
			um.unlock_system("achievements", "¡Registro de Logros Desbloqueado!", "Completaste «%s». Ya puedes consultar tus logros." % a.title)
			if available_skill_points > 0:
				um.unlock_system("skills", "¡Árbol de Habilidades Desbloqueado!", "Has ganado puntos de habilidad para mejorar a tu héroe.")
		achievement_unlocked.emit(a)
	else:
		achievement_states[ach_id] = st


func get_unlocked_achievements_count() -> int:
	var c := 0
	for st: Dictionary in achievement_states.values():
		if bool(st.get("unlocked", false)):
			c += 1
	return c


func get_completed_main_level_count() -> int:
	var c := 0
	for i in range(1, 11):
		c += int(map_states.get("map_%d" % i, {}).get("completed_levels", 0))
	return c


func get_completed_secret_level_count() -> int:
	var c := 0
	for i in range(1, 6):
		c += int(map_states.get("secret_%d" % i, {}).get("completed_levels", 0))
	return c


func get_total_completion_percent() -> float:
	var total := 225.0
	var done := float(get_completed_main_level_count() + get_completed_secret_level_count())
	return clampf((done / total) * 100.0, 0.0, 100.0)


func get_resume_level() -> DataModels.LevelData:
	if levels_by_id.has(current_level_id) and is_level_unlocked(current_level_id):
		return levels_by_id[current_level_id]
	for l in levels:
		if is_level_unlocked(l.id) and not (str(level_states[l.id]["state"]) in ["COMPLETED", "MASTERED"]):
			return l
	return levels_by_id.get("map_1_lvl1", null)


func to_dict() -> Dictionary:
	return {
		"level": level,
		"current_exp": current_exp,
		"exp_to_next": exp_to_next,
		"total_exp_earned": total_exp_earned,
		"available_skill_points": available_skill_points,
		"total_skill_points_earned": total_skill_points_earned,
		"unlocked_skills": unlocked_skills.duplicate(),
		"inventory_counts": inventory_counts.duplicate(),
		"equipped_weapon_id": equipped_weapon_id,
		"equipped_armor_id": equipped_armor_id,
		"map_states": map_states.duplicate(true),
		"discovered_secret_maps": discovered_secret_maps.duplicate(),
		"level_states": level_states.duplicate(true),
		"defeated_bosses": defeated_bosses.duplicate(),
		"achievement_states": achievement_states.duplicate(true),
		"hospital_terminal_activated": hospital_terminal_activated,
		"morgue_door_opened": morgue_door_opened,
		"crimson_trial_cleared": crimson_trial_cleared,
		"current_level_id": current_level_id,
		"play_time_seconds": play_time_seconds,
		"enemies_defeated_total": enemies_defeated_total,
		"checkpoint_state": checkpoint_state.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	level = maxi(1, int(d.get("level", 1)))
	current_exp = maxi(0, int(d.get("current_exp", 0)))
	exp_to_next = calculate_exp_for_level(level)
	total_exp_earned = maxi(0, int(d.get("total_exp_earned", 0)))
	available_skill_points = maxi(0, int(d.get("available_skill_points", 0)))
	total_skill_points_earned = maxi(0, int(d.get("total_skill_points_earned", 0)))
	unlocked_skills = d.get("unlocked_skills", {}).duplicate()
	_rebuild_skill_effects()
	inventory_counts = d.get("inventory_counts", {}).duplicate()
	equipped_weapon_id = str(d.get("equipped_weapon_id", ""))
	equipped_armor_id = str(d.get("equipped_armor_id", ""))
	if d.has("map_states") and d["map_states"] is Dictionary:
		for k in d["map_states"].keys():
			map_states[k] = d["map_states"][k].duplicate()
	discovered_secret_maps.clear()
	if d.has("discovered_secret_maps") and d["discovered_secret_maps"] is Dictionary:
		for sk in d["discovered_secret_maps"].keys():
			discovered_secret_maps[str(sk)] = bool(d["discovered_secret_maps"][sk])
	else:
		# Migration for legacy saves lacking discovered_secret_maps
		for m in maps:
			if m.secret and (bool(map_states.get(m.id, {}).get("unlocked", false)) or int(map_states.get(m.id, {}).get("completed_levels", 0)) > 0):
				discovered_secret_maps[m.id] = true
				map_states[m.id]["discovered"] = true
	if d.has("level_states") and d["level_states"] is Dictionary:
		for k in d["level_states"].keys():
			level_states[k] = d["level_states"][k].duplicate()
	defeated_bosses = d.get("defeated_bosses", {}).duplicate()
	if d.has("achievement_states") and d["achievement_states"] is Dictionary:
		for k in d["achievement_states"].keys():
			achievement_states[k] = d["achievement_states"][k].duplicate()
	hospital_terminal_activated = bool(d.get("hospital_terminal_activated", false))
	morgue_door_opened = bool(d.get("morgue_door_opened", false))
	crimson_trial_cleared = bool(d.get("crimson_trial_cleared", false))
	current_level_id = str(d.get("current_level_id", "map_1_lvl1"))
	play_time_seconds = float(d.get("play_time_seconds", 0.0))
	enemies_defeated_total = int(d.get("enemies_defeated_total", 0))
	checkpoint_state = d.get("checkpoint_state", {}).duplicate(true)
	if has_node("/root/QuestManager"):
		get_node("/root/QuestManager").sync_with_progression()
	progression_changed.emit()
	inventory_changed.emit()
	skills_changed.emit()
	maps_changed.emit()
