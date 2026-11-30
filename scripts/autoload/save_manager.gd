extends Node

## Robust Local Save Manager (v4):
## - Multi-slot campaign saves (slot_1, slot_2, slot_3)
## - Strictly isolated to active user://saves/ directory (zero automatic legacy folder or Java resurrection)
## - Atomic .tmp -> .json + .bak writes, corruption fallback, UnlockManager & QuestManager persistence
## - Independent user://settings.cfg with VSync, resolution, language, audio buses, controls, graphics

const SAVE_VERSION := 4
const SETTINGS_PATH := "user://settings.cfg"
const PROFILES_PATH := "user://profiles.json"
const SAVES_DIR := "user://saves"

var current_profile_id: String = "slot_1"
var current_profile_name: String = "Viajero"
var current_gender: String = "Hombre"
var selected_character_id: String = "duelist"

var graphics_settings: Dictionary = {
	"quality": "HIGH",
	"fullscreen": false,
	"vsync": true,
	"particles": true,
	"shadows": true,
	"effects": true,
	"camera_shake": true,
	"reduce_motion": false,
	"ui_scale": 1.0,
	"resolution_index": 1,
	"language_index": 0,
}
var remembered_username: String = ""
var remember_user: bool = true

var _profiles: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES_DIR))
	load_settings()
	load_profiles()
	ensure_local_profile()


func reset_settings_to_defaults() -> void:
	graphics_settings = {
		"quality": "HIGH",
		"fullscreen": false,
		"vsync": true,
		"particles": true,
		"shadows": true,
		"effects": true,
		"camera_shake": true,
		"reduce_motion": false,
		"ui_scale": 1.0,
		"resolution_index": 1,
		"language_index": 0,
	}
	AudioManager.bus_volumes = {
		"Master": 0.85,
		"Music": 0.70,
		"SFX": 0.85,
		"Ambient": 0.60,
		"Notifications": 0.90,
	}
	AudioManager.set_muted(false)
	InputManager.reset_to_defaults()
	apply_graphics_settings()
	save_settings()


func load_profiles() -> void:
	_profiles.clear()
	if FileAccess.file_exists(PROFILES_PATH):
		var f := FileAccess.open(PROFILES_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary and parsed.has("profiles"):
				_profiles = parsed["profiles"]


func _save_profiles() -> void:
	_write_atomic_json(PROFILES_PATH, {"schema_version": 2, "profiles": _profiles})


func ensure_local_profile() -> void:
	var candidates := list_available_save_slots()
	if not remembered_username.is_empty() and has_save(remembered_username.to_lower()):
		_activate_local_profile(remembered_username.to_lower())
		load_game(current_profile_id)
		return
	for cand in ["admin", "slot_1", "default", "slot_2", "slot_3"]:
		if cand in candidates and has_save(cand):
			_activate_local_profile(cand)
			load_game(current_profile_id)
			return
	_activate_local_profile("slot_1")
	ProgressionManager.reset_all()
	NarrativeManager.reset_all()


func _activate_local_profile(profile_id: String) -> void:
	var key := profile_id.strip_edges().to_lower()
	if key.is_empty():
		key = "slot_1"
	if not _profiles.has(key):
		var display := "Ranura 1" if key == "slot_1" else ("Ranura 2" if key == "slot_2" else ("Ranura 3" if key == "slot_3" else ("Admin" if key == "admin" else profile_id)))
		_profiles[key] = {
			"id": key,
			"username": display,
			"password_hash": "",
			"gender": current_gender,
			"character_id": selected_character_id,
			"created_at": Time.get_datetime_string_from_system(),
		}
		_save_profiles()
	var prof: Dictionary = _profiles[key]
	current_profile_id = key
	current_profile_name = str(prof.get("username", "Viajero"))
	current_gender = str(prof.get("gender", "Hombre"))
	selected_character_id = CombatStyleRegistry.normalize_style_id(str(prof.get("character_id", "duelist")))


func set_active_character(char_id: String) -> void:
	var norm := CombatStyleRegistry.normalize_style_id(char_id)
	selected_character_id = norm
	if not current_profile_id.is_empty() and _profiles.has(current_profile_id):
		_profiles[current_profile_id]["character_id"] = norm
		_save_profiles()


func get_save_path(profile_id: String = "") -> String:
	var pid := profile_id if not profile_id.is_empty() else current_profile_id
	if pid.is_empty():
		pid = "slot_1"
	return "%s/%s.json" % [SAVES_DIR, pid]


func has_save(profile_id: String = "") -> bool:
	var p := get_save_path(profile_id)
	return FileAccess.file_exists(p) or FileAccess.file_exists(p + ".bak")


func delete_save(slot_id: String) -> void:
	var key := slot_id.strip_edges().to_lower()
	if key.is_empty():
		return
	for suffix in ["", ".bak", ".tmp"]:
		var abs_path := ProjectSettings.globalize_path(get_save_path(key) + suffix)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)
	if _profiles.has(key):
		_profiles.erase(key)
		_save_profiles()
	if current_profile_id == key:
		current_profile_id = "slot_1"
	if remembered_username == key:
		remembered_username = ""


func has_valid_campaign_save() -> bool:
	for s in list_available_save_slots():
		if not _read_json_with_backup(get_save_path(s)).is_empty():
			return true
	return false


func list_available_save_slots() -> Array[String]:
	var found: Array[String] = []
	var abs_dir := ProjectSettings.globalize_path(SAVES_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var dir := DirAccess.open(abs_dir)
		if dir != null:
			dir.list_dir_begin()
			var f := dir.get_next()
			while f != "":
				if not dir.current_is_dir() and f.ends_with(".json"):
					var base := f.trim_suffix(".json")
					if not (base in found):
						found.append(base)
				f = dir.get_next()
			dir.list_dir_end()
	return found


func get_slot_summary(slot_id: String) -> Dictionary:
	var d := _read_json_with_backup(get_save_path(slot_id))
	if d.is_empty():
		return {"exists": false, "slot_id": slot_id}
	var pr: Dictionary = d.get("progression", {})
	return {
		"exists": true,
		"slot_id": slot_id,
		"player_name": str(d.get("player_name", slot_id)),
		"level": int(pr.get("level", 1)),
		"current_level_id": str(pr.get("current_level_id", "map_1_lvl1")),
		"datetime": str(d.get("datetime", "")),
		"play_time": float(pr.get("play_time_seconds", 0.0)),
	}


func save_game(checkpoint_override: Dictionary = {}) -> bool:
	if current_profile_id.is_empty():
		current_profile_id = "slot_1"
	if has_node("/root/GameManager") and get_node("/root/GameManager").is_transitioning():
		return false
	if not checkpoint_override.is_empty():
		ProgressionManager.checkpoint_state = checkpoint_override.duplicate(true)
	var payload := {
		"save_version": SAVE_VERSION,
		"game_title": "ECLIPSE: El Último Umbral",
		"timestamp": Time.get_unix_time_from_system(),
		"datetime": Time.get_datetime_string_from_system(),
		"profile_id": current_profile_id,
		"player_name": current_profile_name,
		"player_gender": current_gender,
		"selected_character": selected_character_id,
		"progression": ProgressionManager.to_dict(),
		"narrative": NarrativeManager.to_dict(),
		"unlocks": UnlockManager.to_dict() if has_node("/root/UnlockManager") else {},
		"quests": QuestManager.to_dict() if has_node("/root/QuestManager") else {},
	}
	remembered_username = current_profile_id
	save_settings()
	var ok := _write_atomic_json(get_save_path(), payload, true)
	if ok:
		_activate_local_profile(current_profile_id)
	return ok


func load_game(slot_id: String = "") -> bool:
	if not slot_id.is_empty():
		_activate_local_profile(slot_id)
	var path := get_save_path()
	var data := _read_json_with_backup(path)
	if data.is_empty():
		return false
	if not _validate_save_dict(data):
		return false
	current_profile_name = str(data.get("player_name", current_profile_name))
	current_gender = str(data.get("player_gender", current_gender))
	selected_character_id = CombatStyleRegistry.normalize_style_id(str(data.get("selected_character", selected_character_id)))
	if data.has("progression") and data["progression"] is Dictionary:
		ProgressionManager.from_dict(data["progression"])
	if data.has("narrative") and data["narrative"] is Dictionary:
		NarrativeManager.from_dict(data["narrative"])
	if has_node("/root/QuestManager") and data.has("quests") and data["quests"] is Dictionary:
		QuestManager.from_dict(data["quests"])
	if has_node("/root/UnlockManager"):
		if data.has("unlocks") and data["unlocks"] is Dictionary and not data["unlocks"].is_empty():
			UnlockManager.from_dict(data["unlocks"])
		else:
			UnlockManager.sync_from_progression_state()
	return true


func start_new_campaign(slot_id: String = "slot_1", player_alias: String = "Viajero", char_id: String = "duelist") -> void:
	var norm_style := CombatStyleRegistry.normalize_style_id(char_id)
	_activate_local_profile(slot_id)
	current_profile_name = player_alias.strip_edges() if not player_alias.strip_edges().is_empty() else current_profile_name
	selected_character_id = norm_style
	_profiles[current_profile_id]["username"] = current_profile_name
	_profiles[current_profile_id]["character_id"] = norm_style
	_save_profiles()
	ProgressionManager.reset_all()
	NarrativeManager.reset_all()
	save_game()


func _validate_save_dict(d: Dictionary) -> bool:
	return d.has("save_version") and d.has("progression") and d.has("narrative")


func _write_atomic_json(path: String, data: Dictionary, create_backup: bool = false) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()

	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := abs_path + ".bak"
	if create_backup and FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.rename_absolute(abs_path, abs_bak)
	var err := DirAccess.rename_absolute(abs_tmp, abs_path)
	return err == OK


func _read_json_with_backup(path: String) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if FileAccess.file_exists(candidate):
			var f := FileAccess.open(candidate, FileAccess.READ)
			if f != null:
				var parsed: Variant = JSON.parse_string(f.get_as_text())
				f.close()
				if parsed is Dictionary:
					return parsed as Dictionary
	return {}


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("auth", "remember_user", remember_user)
	cfg.set_value("auth", "remembered_username", remembered_username if remember_user else "")
	cfg.set_value("audio", "data", AudioManager.to_dict())
	cfg.set_value("input", "bindings", InputManager.to_dict())
	for k in graphics_settings.keys():
		cfg.set_value("graphics", str(k), graphics_settings[k])
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		apply_graphics_settings()
		return
	remember_user = bool(cfg.get_value("auth", "remember_user", true))
	remembered_username = str(cfg.get_value("auth", "remembered_username", ""))
	var audio_dict: Variant = cfg.get_value("audio", "data", {})
	if audio_dict is Dictionary:
		AudioManager.from_dict(audio_dict)
	var input_dict: Variant = cfg.get_value("input", "bindings", {})
	if input_dict is Dictionary:
		InputManager.from_dict(input_dict)
	for k in graphics_settings.keys():
		graphics_settings[k] = cfg.get_value("graphics", str(k), graphics_settings[k])
	apply_graphics_settings()


func apply_graphics_settings() -> void:
	var is_fs := bool(graphics_settings.get("fullscreen", false))
	var vsync_on := bool(graphics_settings.get("vsync", true))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED)
		if is_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var res_list := [
				Vector2i(1024, 576),
				Vector2i(1280, 720),
				Vector2i(1600, 900),
				Vector2i(1920, 1080),
				Vector2i(2560, 1440),
				Vector2i(2560, 1080),
				Vector2i(1280, 800),
				Vector2i(1024, 768),
			]
			var idx := clampi(int(graphics_settings.get("resolution_index", 1)), 0, res_list.size() - 1)
			DisplayServer.window_set_size(res_list[idx])
	var ui_scale := clampf(float(graphics_settings.get("ui_scale", 1.0)), 0.85, 1.35)
	if get_tree() != null and get_tree().root != null:
		get_tree().root.content_scale_factor = ui_scale
