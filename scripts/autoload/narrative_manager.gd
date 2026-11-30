extends Node

## Manages story characters (Elena, Doña Carmen, 4 Allies, Vane),
## narrative decisions with real consequences, horror notes/rooms, cutscenes,
## and the deterministic EndingEvaluator for all 4 endings.

signal narrative_updated

var playable_characters: Array[Dictionary] = []
var family_data: Array[Dictionary] = []
var allies_data: Array[Dictionary] = []
var antagonist_data: Dictionary = {}
var cutscenes: Dictionary = {}
var decisions_data: Array[Dictionary] = []
var decisions_by_id: Dictionary = {}
var notes_data: Array[Dictionary] = []
var notes_by_id: Dictionary = {}
var secret_rooms_data: Array[Dictionary] = []
var endings_data: Array[DataModels.EndingData] = []
var endings_by_id: Dictionary = {}

# Dynamic saveable state
var partner_rescued: bool = false
var partner_alive: bool = true
var mother_rescued: bool = false
var mother_alive: bool = true
var protagonist_alive: bool = true
var ally_states: Dictionary = {}
var decision_choices: Dictionary = {}
var discovered_notes: Dictionary = {}
var visited_secret_rooms: Dictionary = {}
var unlocked_endings: Dictionary = {} # ending_id -> {type, baby_gender, score, unlocked_at}


func _ready() -> void:
	_load_narrative_data()
	reset_all()


func _load_narrative_data() -> void:
	var c_json: Variant = DataLoader.load_json("res://data/characters/characters.json")
	if c_json is Dictionary:
		for p in c_json.get("playable", []):
			playable_characters.append(p)
		for fm in c_json.get("family", []):
			family_data.append(fm)
		for al in c_json.get("allies", []):
			allies_data.append(al)
		if c_json.has("antagonist") and c_json["antagonist"] is Dictionary:
			antagonist_data = c_json["antagonist"]

	var cu_json: Variant = DataLoader.load_json("res://data/dialogues/cutscenes.json")
	if cu_json is Dictionary and cu_json.has("cutscenes"):
		var map_c: Dictionary = cu_json["cutscenes"]
		for k in map_c.keys():
			cutscenes[k] = DataModels.DialogueData.from_dict(map_c[k])

	var dec_json: Variant = DataLoader.load_json("res://data/dialogues/decisions.json")
	if dec_json is Dictionary:
		for d in dec_json.get("decisions", []):
			decisions_data.append(d)
			decisions_by_id[str(d["id"])] = d

	var n_json: Variant = DataLoader.load_json("res://data/dialogues/notes.json")
	if n_json is Dictionary:
		for n in n_json.get("notes", []):
			notes_data.append(n)
			notes_by_id[str(n["id"])] = n
		for r in n_json.get("secret_rooms", []):
			secret_rooms_data.append(r)

	var e_json: Variant = DataLoader.load_json("res://data/endings/endings.json")
	if e_json is Dictionary:
		for e in e_json.get("endings", []):
			var ed := DataModels.EndingData.from_dict(e)
			endings_data.append(ed)
			endings_by_id[ed.id] = ed


func reset_all() -> void:
	partner_rescued = false
	partner_alive = true
	mother_rescued = false
	mother_alive = true
	protagonist_alive = true
	ally_states.clear()
	for al in allies_data:
		ally_states[str(al["id"])] = {"alive": true, "relationship": 1}
	decision_choices.clear()
	for d in decisions_data:
		decision_choices[str(d["id"])] = 0
	discovered_notes.clear()
	visited_secret_rooms.clear()
	unlocked_endings.clear()
	narrative_updated.emit()


func get_playable_character(char_id: String) -> Dictionary:
	var st := CombatStyleRegistry.get_style(char_id)
	if not st.is_empty():
		var out := st.duplicate(true)
		out["display_name"] = str(st.get("name", "Duelista de Acero"))
		return out
	for c in playable_characters:
		if str(c["id"]) == char_id:
			return c
	return playable_characters[0] if not playable_characters.is_empty() else {}


func get_alive_allies_count() -> int:
	var c := 0
	for st: Dictionary in ally_states.values():
		if bool(st.get("alive", false)):
			c += 1
	return c


func are_all_allies_alive() -> bool:
	return not ally_states.is_empty() and get_alive_allies_count() == ally_states.size()


func is_ally_alive(ally_id: String) -> bool:
	return bool(ally_states.get(ally_id, {}).get("alive", false))


func set_partner_rescued(v: bool) -> void:
	partner_rescued = v
	narrative_updated.emit()


func set_mother_rescued(v: bool) -> void:
	mother_rescued = v
	narrative_updated.emit()


func make_decision(decision_id: String, option: int) -> void:
	if not decisions_by_id.has(decision_id):
		return
	decision_choices[decision_id] = option
	match decision_id:
		"dec_hospital_ambush":
			if option == 2:
				ally_states["marcus"]["alive"] = false
				NotificationManager.post("Caída en el equipo", "Marcus ha resultado gravemente herido en el gas.", NotificationManager.Category.NARRATIVE, true)
			else:
				ally_states["marcus"]["relationship"] = mini(5, int(ally_states["marcus"]["relationship"]) + 1)
				ally_states["valeria"]["relationship"] = mini(5, int(ally_states["valeria"]["relationship"]) + 1)
		"dec_sanatorium_valve":
			if option == 2:
				ally_states["dante"]["alive"] = false
				NotificationManager.post("Caída en el equipo", "Dante no logró salir antes del colapso de la válvula.", NotificationManager.Category.NARRATIVE, true)
			else:
				ally_states["sora"]["relationship"] = mini(5, int(ally_states["sora"]["relationship"]) + 1)
		"dec_mother_cell":
			mother_rescued = true
			if option == 2:
				mother_alive = false
				NotificationManager.post("Tragedia en el rescate", "Doña Carmen cayó durante la infiltración apresurada.", NotificationManager.Category.NARRATIVE, true)
			else:
				mother_alive = true
				ProgressionManager.unlock_achievement("ach_rescue_mother")
		"dec_partner_citadel":
			partner_rescued = true
			if option == 2:
				partner_alive = false
				protagonist_alive = false
				NotificationManager.post("Herida mortal", "Vane ha aprovechado tu furia ciega para atravesar a Elena y a ti.", NotificationManager.Category.NARRATIVE, true)
			else:
				partner_alive = true
				protagonist_alive = true
				ProgressionManager.unlock_achievement("ach_rescue_partner")
	if are_all_allies_alive() and partner_rescued and mother_rescued and partner_alive and mother_alive:
		ProgressionManager.unlock_achievement("ach_no_one_left_behind")
	ProgressionManager.check_secret_map_unlocks()
	narrative_updated.emit()
	SaveManager.save_game()


func get_decision_choice(decision_id: String) -> int:
	return int(decision_choices.get(decision_id, 0))


func get_cumulative_choice_metric() -> int:
	var sum := 0
	for k in decision_choices.keys():
		sum += int(decision_choices[k]) * 37
	return sum


func discover_note(note_id: String) -> Dictionary:
	if not notes_by_id.has(note_id):
		return {}
	var is_new := not is_note_discovered(note_id)
	discovered_notes[note_id] = true
	var note: Dictionary = notes_by_id[note_id]
	if is_new:
		NotificationManager.post("Documento encontrado", str(note["title"]), NotificationManager.Category.SECRET)
		ProgressionManager.report_achievement_progress("ach_secret_hunter", discovered_notes.size(), true)
		ProgressionManager.check_secret_map_unlocks()
	narrative_updated.emit()
	return note


func is_note_discovered(note_id: String) -> bool:
	return bool(discovered_notes.get(note_id, false))


func visit_secret_room(room_id: String) -> void:
	if not bool(visited_secret_rooms.get(room_id, false)):
		visited_secret_rooms[room_id] = true
		NotificationManager.post("Nuevo secreto descubierto", "Has hallado una habitación oculta de terror.", NotificationManager.Category.SECRET, true)
		ProgressionManager.report_achievement_progress("ach_secret_hunter", discovered_notes.size() + visited_secret_rooms.size(), true)
	narrative_updated.emit()


func evaluate_ending(save_record: bool = true) -> Dictionary:
	var p_ok := protagonist_alive and partner_alive and partner_rescued
	var m_ok := mother_alive and mother_rescued
	var all_allies := are_all_allies_alive()
	var alive_allies := get_alive_allies_count()

	var main_done := ProgressionManager.get_completed_main_level_count()
	var secret_done := ProgressionManager.get_completed_secret_level_count()
	var bosses_done := ProgressionManager.defeated_bosses.size()
	var skills_done := ProgressionManager.are_all_skills_unlocked()
	var required_non_ending_ach := 16 # 20 total - 4 ending achievements
	var non_ending_ach := 0
	for a in ProgressionManager.achievements:
		if a.category != "ENDINGS" and bool(ProgressionManager.achievement_states.get(a.id, {}).get("unlocked", false)):
			non_ending_ach += 1

	# Deterministic baby gender saved once evaluated so reloading never alters it
	var existing_perfect: Dictionary = unlocked_endings.get("PERFECT_ENDING", {})
	var baby_gender := str(existing_perfect.get("baby_gender", ""))
	if baby_gender.is_empty():
		var seed_val := get_cumulative_choice_metric() + ProgressionManager.total_exp_earned + main_done
		baby_gender = "Niña (Victoria)" if (seed_val % 2 == 0) else "Niño (Manuel)"

	var ending_id := "LOOP_ENDING"
	# 1. Perfect Ending (100% completion + all secret maps + all bosses + all skills + everyone alive)
	if main_done >= 200 and secret_done >= 25 and bosses_done >= 15 and skills_done and non_ending_ach >= required_non_ending_ach and p_ok and m_ok and all_allies:
		ending_id = "PERFECT_ENDING"
	# 2. Good Ending: Save Elena, Doña Carmen, and ALL squad members
	elif p_ok and m_ok and all_allies:
		ending_id = "GOOD_ENDING"
	# 3. Tragic Ending: Team survives to avenge, protagonist & Elena fall
	elif alive_allies >= 2 and (not partner_alive or not protagonist_alive):
		ending_id = "TRAGIC_ENDING"
	else:
		ending_id = "LOOP_ENDING"

	var result := {
		"type": ending_id,
		"baby_gender": baby_gender if ending_id == "PERFECT_ENDING" else "",
		"score": ProgressionManager.total_exp_earned,
	}
	if save_record:
		record_ending(ending_id, str(result["baby_gender"]), int(result["score"]))
	return result


func confirm_ending_completed(ending_id: String, baby_gender: String, score: int) -> void:
	record_ending(ending_id, baby_gender, score, false)
	if has_node("/root/UnlockManager"):
		get_node("/root/UnlockManager").unlock_system(
			"endings_gallery",
			"¡Galería de Finales Desbloqueada!",
			"Has completado tu primer final. La Galería de Finales ya está disponible desde el menú."
		)


func record_ending(ending_id: String, baby_gender: String, score: int, silent: bool = false) -> void:
	if ending_id.is_empty():
		return
	var prev_baby := str(unlocked_endings.get(ending_id, {}).get("baby_gender", ""))
	var final_baby := prev_baby if not prev_baby.is_empty() else baby_gender
	unlocked_endings[ending_id] = {
		"type": ending_id,
		"baby_gender": final_baby,
		"score": score,
		"unlocked_at": Time.get_datetime_string_from_system(),
	}
	if not silent:
		var ed: DataModels.EndingData = endings_by_id.get(ending_id, null)
		if ed != null:
			NotificationManager.post("Final desbloqueado", ed.title, NotificationManager.Category.ACHIEVEMENT, true)
		if has_node("/root/UnlockManager"):
			get_node("/root/UnlockManager").unlock_system(
				"endings_gallery",
				"¡Galería de Finales Desbloqueada!",
				"Has completado tu primer final (%s)." % (ed.title if ed != null else ending_id)
			)
		match ending_id:
			"GOOD_ENDING":
				ProgressionManager.unlock_achievement("ach_good_ending")
			"TRAGIC_ENDING":
				ProgressionManager.unlock_achievement("ach_tragic_ending")
			"PERFECT_ENDING":
				ProgressionManager.unlock_achievement("ach_perfect_ending")
			"LOOP_ENDING":
				ProgressionManager.unlock_achievement("ach_loop_ending")
	narrative_updated.emit()


func is_ending_unlocked(ending_id: String) -> bool:
	return unlocked_endings.has(ending_id)


func to_dict() -> Dictionary:
	return {
		"partner_rescued": partner_rescued,
		"partner_alive": partner_alive,
		"mother_rescued": mother_rescued,
		"mother_alive": mother_alive,
		"protagonist_alive": protagonist_alive,
		"ally_states": ally_states.duplicate(true),
		"decision_choices": decision_choices.duplicate(),
		"discovered_notes": discovered_notes.duplicate(),
		"visited_secret_rooms": visited_secret_rooms.duplicate(),
		"unlocked_endings": unlocked_endings.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	partner_rescued = bool(d.get("partner_rescued", false))
	partner_alive = bool(d.get("partner_alive", true))
	mother_rescued = bool(d.get("mother_rescued", false))
	mother_alive = bool(d.get("mother_alive", true))
	protagonist_alive = bool(d.get("protagonist_alive", true))
	if d.has("ally_states") and d["ally_states"] is Dictionary:
		for k in d["ally_states"].keys():
			ally_states[k] = d["ally_states"][k].duplicate()
	if d.has("decision_choices") and d["decision_choices"] is Dictionary:
		for k in d["decision_choices"].keys():
			decision_choices[k] = int(d["decision_choices"][k])
	discovered_notes = d.get("discovered_notes", {}).duplicate()
	visited_secret_rooms = d.get("visited_secret_rooms", {}).duplicate()
	unlocked_endings = d.get("unlocked_endings", {}).duplicate(true)
	narrative_updated.emit()
