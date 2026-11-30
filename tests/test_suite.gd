extends SceneTree

## Comprehensive automated headless test suite for ECLIPSE: El Último Umbral.
## Run with: godot --headless --path <project> --script res://tests/test_suite.gd

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passes += 1
		print("[PASS] %s" % label)
	else:
		_failures += 1
		printerr("[FAIL] %s" % label)


func _run_all_tests() -> void:
	print("=== ECLIPSE: EL ÚLTIMO UMBRAL GODOT 4.7.2 TEST SUITE ===")

	var audio_mgr := root.get_node_or_null("AudioManager")
	var input_mgr := root.get_node_or_null("InputManager")
	var notif_mgr := root.get_node_or_null("NotificationManager")
	var unlock_mgr := root.get_node_or_null("UnlockManager")
	var prog_mgr := root.get_node_or_null("ProgressionManager")
	var narr_mgr := root.get_node_or_null("NarrativeManager")
	var save_mgr := root.get_node_or_null("SaveManager")
	var game_mgr := root.get_node_or_null("GameManager")
	var quest_mgr := root.get_node_or_null("QuestManager")
	var weap_mgr := root.get_node_or_null("WeaponManager")

	_assert(audio_mgr != null and input_mgr != null and notif_mgr != null and unlock_mgr != null and weap_mgr != null, "Core Audio/Input/Notification/Unlock/Weapon autoloads loaded")
	_assert(prog_mgr != null and narr_mgr != null and save_mgr != null and game_mgr != null and quest_mgr != null, "Core Progression/Narrative/Save/Game/Quest autoloads loaded")
	if prog_mgr == null or narr_mgr == null or save_mgr == null or unlock_mgr == null or quest_mgr == null or weap_mgr == null:
		quit(1)
		return

	# Snapshot user settings & active slot so headless tests never alter real player saves
	var prev_profile_id: String = save_mgr.current_profile_id
	var prev_remembered: String = save_mgr.remembered_username
	var prev_char_id: String = save_mgr.selected_character_id
	save_mgr.selected_character_id = "duelist"
	var prev_vsync: bool = bool(save_mgr.graphics_settings.get("vsync", true))
	var prev_reduce: bool = bool(save_mgr.graphics_settings.get("reduce_motion", false))
	var prev_sfx: float = audio_mgr.get_bus_volume("SFX")

	# 0. Brand Identity & Removed Legacy Clutter
	var app_name := str(ProjectSettings.get_setting("application/config/name", ""))
	_assert(("ECLIPSE" in app_name) and not ("ecos del umbral" in app_name.to_lower()) and not ("krunker" in app_name.to_lower()), "Project cleanly branded to ECLIPSE: El Último Umbral")
	_assert(not ResourceLoader.exists("res://scenes/ui/login/login_screen.tscn"), "Obsolete login screen removed from project")
	_assert(ResourceLoader.exists("res://assets/images/ui/logo.png") and ResourceLoader.exists("res://assets/images/ui/app_icon.png"), "Custom ECLIPSE logo and emblem exist")
	_assert(ResourceLoader.exists("res://assets/images/backgrounds/bg_eclipse_menu.png"), "Gothic Eclipse menu backdrop exists")
	_assert(ResourceLoader.exists("res://assets/images/characters/protagonist/unarmed/protagonist_unarmed_idle_0.png"), "Unarmed hero sprites separated cleanly")
	_assert(ResourceLoader.exists("res://resources/themes/dark_fantasy_theme.tres"), "Dark fantasy UI theme exists")
	_assert(ResourceLoader.exists("res://assets/audio/music/cinematic_main_theme.wav"), "Main cinematic soundtrack loaded cleanly")

	# 1. Data, Registries & 15-World Weapon Arsenal
	_assert(prog_mgr.maps.size() == 15, "15 maps loaded (10 main + 5 secret)")
	_assert(prog_mgr.levels.size() == 225, "225 levels loaded (200 main + 25 secret)")
	_assert(prog_mgr.bosses_by_id.size() == 15, "15 bosses loaded (10 main + 5 secret)")
	_assert(prog_mgr.items_by_id.size() >= 30, "30+ items loaded including 15-world weapons (%d)" % prog_mgr.items_by_id.size())
	_assert(weap_mgr.weapons_by_id.size() >= 17, "WeaponManager loaded Unarmed + 16 world/secret weapon configs (%d)" % weap_mgr.weapons_by_id.size())
	var all_worlds_weapons := true
	for m: DataModels.MapData in prog_mgr.maps:
		var wid := str(weap_mgr.get_world_weapon_id(m.id))
		var wd: WeaponData = weap_mgr.get_weapon(wid)
		if wd == null or wd.primary_attack == null or wd.secondary_attack == null or wd.special_attack == null:
			all_worlds_weapons = false
			printerr("Missing modular weapon config for map: ", m.id)
	_assert(all_worlds_weapons, "All 15 worlds (10 main + 5 secret) have unique modular WeaponData & AttackData sets")
	_assert(prog_mgr.skills.size() >= 120, "120+ skills loaded across 10 branches (%d)" % prog_mgr.skills.size())
	var skill_branches := {}
	for sk_item: DataModels.SkillData in prog_mgr.skills:
		skill_branches[sk_item.branch] = true
	_assert(skill_branches.size() >= 10, "All 10 RPG Skill Tree branches loaded (%d)" % skill_branches.size())
	_assert(CombatStyleRegistry.get_all_styles().size() == 10, "All 10 Combat Styles loaded")
	_assert(prog_mgr.achievements.size() >= 18, "18+ achievements loaded (%d)" % prog_mgr.achievements.size())
	_assert(narr_mgr.notes_data.size() >= 10, "10+ narrative notes loaded")
	_assert(narr_mgr.decisions_data.size() == 4, "4 narrative decisions loaded")
	_assert(narr_mgr.cutscenes.size() == 5, "5 cutscenes loaded (intro + 4 endings)")
	_assert(narr_mgr.endings_data.size() == 4, "4 endings loaded")
	_assert(quest_mgr.quests.size() == 5, "5 campaign quests loaded")

	# 2. Level Navigation Audit Across ALL 225 Levels (15 Worlds - Classic 30t & Extended 96t) + 90-Min Pacing
	var nav_failures := 0
	var ext_failures := 0
	for lvl: DataModels.LevelData in prog_mgr.levels:
		var nav_res := LevelNavigationValidator.validate_level_navigation(lvl, 30)
		if not bool(nav_res["ok"]):
			nav_failures += 1
			printerr("Level navigation blocked (30t): ", lvl.id, " ", nav_res)
		var lplan := LevelPacingPlanner.build_level_plan(lvl, prog_mgr.maps_by_id.get(lvl.map_id, null))
		var w_ext := int(lplan["arena_width_tiles"])
		var ext_res := LevelNavigationValidator.validate_level_navigation(lvl, w_ext)
		if not bool(ext_res["ok"]):
			ext_failures += 1
			printerr("Level navigation blocked (extended): ", lvl.id, " ", ext_res)
	_assert(nav_failures == 0 and ext_failures == 0, "LevelNavigationValidator verified all 225 levels (30t & expansive 176-240t) passable")
	var plan_m1 := LevelPacingPlanner.build_level_plan(prog_mgr.levels_by_id["map_1_lvl1"], prog_mgr.maps_by_id["map_1"])
	var plan_m10 := LevelPacingPlanner.build_level_plan(prog_mgr.levels_by_id["map_10_lvl15"], prog_mgr.maps_by_id["map_10"])
	_assert(int(plan_m1["planned_duration_minutes"]) >= 80 and int(plan_m1["sector_count"]) >= 9, "LevelPacingPlanner structures main levels into expansive 9-12 sector progression")
	_assert(float(plan_m10["difficulty_index"]) > float(plan_m1["difficulty_index"]) and float(plan_m10["ai_coordination"]) > float(plan_m1["ai_coordination"]), "Progressive AI coordination and difficulty scale across 15 worlds")

	# 2b. Procedural Attack Combinatorics >= 1M / Enemy & >= 10M / Boss + Validator + Anti-Repetition
	var min_enemy_combos := 999999999
	for arch: String in ["scout", "turret", "wraith", "sentinel"]:
		var cap := ProceduralAttackEngine.get_enemy_combination_capacity(arch)
		min_enemy_combos = mini(min_enemy_combos, cap)
	_assert(min_enemy_combos >= 1000000, "All enemy archetypes support >= 1,000,000 legal combinations (min: %d)" % min_enemy_combos)

	var min_boss_combos := 999999999
	var boss_family_sets: Dictionary = {}
	for i in range(1, 11):
		var bid := "boss_%d" % i
		var bcap := BossCombatProfiles.compute_boss_combination_capacity(bid)
		min_boss_combos = mini(min_boss_combos, bcap)
		var fkey := "|".join(BossCombatProfiles.get_profile(bid)["families"])
		boss_family_sets[fkey] = bid
	for i in range(1, 6):
		var sbid := "secret_boss_%d" % i
		min_boss_combos = mini(min_boss_combos, BossCombatProfiles.compute_boss_combination_capacity(sbid))
	_assert(min_boss_combos >= 10000000, "All 10 main & 5 secret bosses support >= 10,000,000 legal combinations (min: %d)" % min_boss_combos)
	_assert(boss_family_sets.size() == 10, "All 10 main bosses possess completely distinct attack family signatures (%d/10)" % boss_family_sets.size())

	var prng := RandomNumberGenerator.new()
	prng.seed = 4242
	var rec_hashes: Array[int] = []
	var unique_hashes: Dictionary = {}
	var t0_usec := Time.get_ticks_usec()
	for _s in range(250):
		var spec := ProceduralAttackEngine.generate_enemy_attack("scout", 220.0, "citadel", 3.5, prng, rec_hashes, null, Vector2.ZERO)
		unique_hashes[spec.hash_id] = true
	var enemy_gen_ms := float(Time.get_ticks_usec() - t0_usec) / 1000.0
	_assert(unique_hashes.size() >= 220 and enemy_gen_ms < 120.0, "Procedural enemy generator yields >= 220/250 unique non-repeating specs in %.2f ms" % enemy_gen_ms)

	var bad_spec := ProceduralAttackEngine.AttackSpec.new()
	bad_spec.telegraph = 0.05
	bad_spec.is_dash = true
	_assert(not ProceduralAttackEngine.validate_attack(bad_spec, true, Vector2.ZERO, null), "AttackValidator blocks unfair telegraph < 0.28s and stationary turret dashes")

	var bt0 := Time.get_ticks_usec()
	var bhashes: Array[int] = []
	var bunique: Dictionary = {}
	var badapt := BossCombatProfiles.AdaptationTracker.new()
	badapt.close_events = 5.0
	for _k in range(500):
		var bspec := BossCombatProfiles.generate_boss_attack("boss_10", 4, 140.0, badapt, prng, bhashes, null, Vector2.ZERO)
		bunique[bspec.hash_id] = true
	var boss_gen_ms := float(Time.get_ticks_usec() - bt0) / 1000.0
	_assert(bunique.size() >= 420 and boss_gen_ms < 180.0 and badapt.get_adaptation_tag() == "ANTI_CLOSE", "Vane 4-phase generator produces >= 420/500 unique attacks in %.2f ms with ANTI_CLOSE adaptation" % boss_gen_ms)

	# 3. Audio Buses, Settings Persistence & Reduce-Motion Accessibility
	for bus in ["Master", "Music", "SFX", "Ambient", "Notifications"]:
		_assert(AudioServer.get_bus_index(bus) >= 0, "Audio bus exists: %s" % bus)
	audio_mgr.set_bus_volume("SFX", 0.5)
	_assert(is_equal_approx(audio_mgr.get_bus_volume("SFX"), 0.5), "AudioManager volume updates")
	save_mgr.graphics_settings["vsync"] = false
	save_mgr.graphics_settings["reduce_motion"] = true
	save_mgr.save_settings()
	save_mgr.graphics_settings["vsync"] = true
	save_mgr.graphics_settings["reduce_motion"] = false
	save_mgr.load_settings()
	_assert(bool(save_mgr.graphics_settings.get("vsync", true)) == false and UIAnimator.is_reduced_motion(), "Settings VSync & Reduce Motion accessibility persist in user://settings.cfg")
	save_mgr.graphics_settings["vsync"] = prev_vsync
	save_mgr.graphics_settings["reduce_motion"] = prev_reduce
	audio_mgr.set_bus_volume("SFX", prev_sfx)
	save_mgr.save_settings()

	# 4. InputMap & Rebinding (Jump MUST be SPACE + Heavy Attack V + Dodge Shift + Legacy S Migration)
	input_mgr.reset_to_defaults()
	_assert(InputMap.has_action(&"jump") and input_mgr.get_key_code(&"jump") == KEY_SPACE, "Default Jump key is SPACE")
	_assert(input_mgr.get_key_label(&"jump") == "ESPACIO", "Jump label cleanly displays ESPACIO")
	_assert(InputMap.has_action(&"heavy_attack") and input_mgr.get_key_code(&"heavy_attack") == KEY_V, "Default Heavy Attack key is V")
	_assert(InputMap.has_action(&"dodge") and input_mgr.get_key_code(&"dodge") == KEY_SHIFT, "Default Dodge key is Shift")
	var conflict: StringName = input_mgr.rebind_action(&"jump", KEY_Z)
	_assert(conflict == &"attack", "Conflict detection catches duplicate Z -> attack")
	_assert(input_mgr.rebind_action(&"jump", KEY_W) == &"", "Rebind Jump to W succeeds")
	input_mgr.reset_to_defaults()
	_assert(input_mgr.get_key_code(&"jump") == KEY_SPACE, "InputManager reset restores SPACE")
	input_mgr.from_dict({"jump": KEY_S, "_bindings_version": 1})
	_assert(input_mgr.get_key_code(&"jump") == KEY_SPACE, "Legacy jump=S binding migrates automatically to SPACE")

	# 5. Scenes Load & Instantiate Validation
	var scene_paths := [
		"res://scenes/boot/boot.tscn",
		"res://scenes/ui/menu/main_menu.tscn",
		"res://scenes/ui/maps/map_selection.tscn",
		"res://scenes/ui/inventory/inventory_screen.tscn",
		"res://scenes/ui/skills/skill_tree.tscn",
		"res://scenes/ui/achievements/achievements_screen.tscn",
		"res://scenes/ui/settings/settings_screen.tscn",
		"res://scenes/ui/notifications/notification_layer.tscn",
		"res://scenes/ui/cutscene/cutscene_player.tscn",
		"res://scenes/ui/endings/endings_gallery.tscn",
		"res://scenes/game/player/player.tscn",
		"res://scenes/game/enemies/enemy.tscn",
		"res://scenes/game/bosses/boss.tscn",
		"res://scenes/game/projectiles/projectile.tscn",
		"res://scenes/game/collectibles/collectible.tscn",
		"res://scenes/game/hud/game_hud.tscn",
		"res://scenes/maps/main/level_arena.tscn",
	]
	for sp in scene_paths:
		var packed := ResourceLoader.load(sp) as PackedScene
		var ok := packed != null
		if ok:
			var inst := packed.instantiate()
			var scr: Script = inst.get_script()
			ok = inst != null and scr != null and scr.can_instantiate()
			if inst != null:
				inst.free()
		_assert(ok, "Scene loads, attaches script & instantiates: %s" % sp)

	# 6. Strict Progressive Unlocks + Unarmed Default
	prog_mgr.reset_all()
	narr_mgr.reset_all()
	quest_mgr.reset_all()
	_assert(prog_mgr.equipped_weapon_id.is_empty() and prog_mgr.inventory_counts.is_empty(), "Fresh New Game starts unarmed with empty inventory")
	_assert(weap_mgr.get_active_weapon_profile().weapon_id == "unarmed", "WeaponManager defaults to Unarmed profile when no weapon equipped")
	_assert(not unlock_mgr.is_unlocked("inventory") and not unlock_mgr.is_unlocked("weapons"), "Inventory and Weapons locked initially")
	_assert(not unlock_mgr.is_unlocked("skills") and not unlock_mgr.is_unlocked("achievements") and not unlock_mgr.is_unlocked("endings_gallery"), "Skills, Achievements, and Endings Gallery locked initially")

	prog_mgr.add_item("potion_health_small", 1, false)
	_assert(unlock_mgr.is_unlocked("inventory") and not unlock_mgr.is_unlocked("weapons"), "Picking up first consumable unlocks Inventory without unlocking Weapons")

	prog_mgr.add_item("weapon_rusty_blade", 1, false)
	_assert(unlock_mgr.is_unlocked("weapons") and unlock_mgr.is_weapon_discovered("weapon_rusty_blade"), "Discovering first weapon unlocks Weapons & records weapon")
	_assert(weap_mgr.get_active_weapon_profile().weapon_id == "weapon_rusty_blade", "Equipping starter weapon updates WeaponManager active profile")

	prog_mgr.add_exp(600)
	_assert(prog_mgr.level >= 2 and prog_mgr.available_skill_points >= 2, "XP grants level-up & skill points")
	_assert(unlock_mgr.is_unlocked("skills"), "Earning skill points unlocks Skill Tree")
	_assert(not unlock_mgr.is_unlocked("achievements") and not unlock_mgr.is_unlocked("endings_gallery"), "Achievements & Endings remain locked until actually earned")

	prog_mgr.unlock_achievement("ach_first_step")
	_assert(unlock_mgr.is_unlocked("achievements"), "Unlocking first real achievement unlocks Achievements panel")

	# 7. Skill Tree, Equip Stats, QuestManager & Secret Map Unlocks
	_assert(not prog_mgr.unlock_skill("surv_2"), "Cannot unlock Tier 2 skill without Tier 1 prerequisite")
	_assert(prog_mgr.unlock_skill("surv_1"), "Unlocks Tier 1 skill Piel Curtida")
	_assert(prog_mgr.get_bonus_max_health() == 25, "Skill Piel Curtida adds +25 max HP")

	save_mgr.set_active_character("shadow_hunter")
	prog_mgr.add_item("weapon_oak_bow", 1, true)
	_assert(prog_mgr.equip_item("weapon_oak_bow", true), "Equip Arco de Roble Ancestral")
	_assert(prog_mgr.get_total_damage() == 28, "Equipped weapon updates total damage")

	prog_mgr.record_boss_defeated("boss_1")
	_assert(quest_mgr.get_active_quest().get("id", "") == "q_san_vesper_truth", "QuestManager advances after defeating boss_1")

	# 7b. Secret Maps Hidden Until Discovered + Partial Condition Guard + Persistence + Legacy Load
	prog_mgr.reset_all()
	narr_mgr.reset_all()
	_assert(prog_mgr.get_discovered_secret_maps_count() == 0 and not prog_mgr.is_secret_map_discovered("secret_1"), "Secret maps remain completely undiscovered at campaign start")
	narr_mgr.discover_note("note_4")
	prog_mgr.check_secret_map_unlocks()
	_assert(not prog_mgr.is_secret_map_discovered("secret_1"), "Partial condition (only 1 hospital note) keeps secret_1 hidden")
	narr_mgr.discover_note("note_4b")
	prog_mgr.hospital_terminal_activated = true
	prog_mgr.check_secret_map_unlocks()
	_assert(prog_mgr.is_secret_map_discovered("secret_1") and prog_mgr.is_map_unlocked("secret_1"), "Full conditions discover and unlock secret_1")

	prog_mgr.reset_all()
	narr_mgr.reset_all()
	narr_mgr.discover_note("note_4")
	narr_mgr.discover_note("note_4b")
	prog_mgr.hospital_terminal_activated = true
	prog_mgr.check_secret_map_unlocks()
	_assert(prog_mgr.is_map_unlocked("secret_1"), "Secret Map 1 unlocks from Hospital notes + terminal")

	prog_mgr.add_item("key_rusty_mine", 1, true)
	prog_mgr.morgue_door_opened = true
	prog_mgr.check_secret_map_unlocks()
	_assert(prog_mgr.is_map_unlocked("secret_2"), "Secret Map 2 unlocks from Rusty Key + Morgue")

	prog_mgr.crimson_trial_cleared = true
	prog_mgr.check_secret_map_unlocks()
	_assert(prog_mgr.is_map_unlocked("secret_3"), "Secret Map 3 unlocks from Crimson time trial")

	prog_mgr.add_item("relic_locket_1", 1, true)
	prog_mgr.add_item("relic_locket_2", 1, true)
	prog_mgr.add_item("relic_locket_3", 1, true)
	prog_mgr.check_secret_map_unlocks()
	_assert(prog_mgr.is_map_unlocked("secret_4"), "Secret Map 4 unlocks from 4 alive allies + 3 lockets")

	for i in range(1, 5):
		prog_mgr.record_boss_defeated("secret_boss_%d" % i)
	prog_mgr.add_item("relic_loop_breaker", 1, true)
	prog_mgr.check_secret_map_unlocks()
	_assert(prog_mgr.is_map_unlocked("secret_5"), "Secret Map 5 unlocks from 4 secret bosses + Loop Breaker")

	# 8. Decisions, EndingEvaluator & Post-Cutscene Gallery Unlock
	narr_mgr.reset_all()
	unlock_mgr.reset_all()
	narr_mgr.make_decision("dec_hospital_ambush", 1)
	narr_mgr.make_decision("dec_sanatorium_valve", 1)
	narr_mgr.make_decision("dec_mother_cell", 1)
	narr_mgr.make_decision("dec_partner_citadel", 1)
	var good_res: Dictionary = narr_mgr.evaluate_ending(false)
	_assert(str(good_res["type"]) == "GOOD_ENDING", "EndingEvaluator -> GOOD_ENDING when family & all allies survive")
	_assert(not unlock_mgr.is_unlocked("endings_gallery"), "Evaluating preview ending keeps Endings Gallery locked until confirmed completion")
	narr_mgr.confirm_ending_completed("GOOD_ENDING", "", 1500)
	_assert(unlock_mgr.is_unlocked("endings_gallery"), "Completing ending cutscene unlocks Endings Gallery")

	narr_mgr.make_decision("dec_sanatorium_valve", 2)
	_assert(not narr_mgr.is_ally_alive("dante"), "dec_sanatorium_valve option 2 kills Dante")
	var not_good: Dictionary = narr_mgr.evaluate_ending(false)
	_assert(str(not_good["type"]) != "GOOD_ENDING", "GOOD_ENDING requires ALL allies alive per narrative rule")

	narr_mgr.reset_all()
	narr_mgr.make_decision("dec_hospital_ambush", 1)
	narr_mgr.make_decision("dec_sanatorium_valve", 1)
	narr_mgr.make_decision("dec_mother_cell", 1)
	narr_mgr.make_decision("dec_partner_citadel", 2)
	var tragic_res: Dictionary = narr_mgr.evaluate_ending(false)
	_assert(str(tragic_res["type"]) == "TRAGIC_ENDING", "EndingEvaluator -> TRAGIC_ENDING on fatal citadel sacrifice")

	# 9. Isolated Multi-Slot Save v4, Checkpoint Persistence & Style Migration
	var qa_slot := "__qa_test_slot"
	save_mgr.delete_save(qa_slot)
	save_mgr.start_new_campaign(qa_slot, "QAHero", "shadow_hunter")
	_assert(save_mgr.has_save(qa_slot), "SaveManager creates campaign slot JSON atomically")
	_assert(not unlock_mgr.is_unlocked("inventory") and not unlock_mgr.is_unlocked("endings_gallery"), "start_new_campaign begins with clean progressive unlocks")

	prog_mgr.add_item("potion_health_small", 1, false)
	narr_mgr.discover_note("note_4")
	narr_mgr.discover_note("note_4b")
	prog_mgr.hospital_terminal_activated = true
	prog_mgr.check_secret_map_unlocks()
	var cp := {
		"in_active_level": true,
		"level_id": "map_1_lvl1",
		"player_x": 888.0,
		"player_y": 520.0,
		"player_health": 88,
		"player_lives": 3,
		"score": 320,
		"elapsed": 14.5,
		"collectibles_got": 1,
		"enemies_defeated": 2,
		"defeated_enemy_indices": [0, 2],
		"collected_item_indices": [1],
	}
	_assert(save_mgr.save_game(cp), "SaveManager saves mid-level checkpoint snapshot cleanly")
	prog_mgr.reset_all()
	narr_mgr.reset_all()
	unlock_mgr.reset_all()
	_assert(save_mgr.load_game(qa_slot), "SaveManager loads saved v4 JSON cleanly")
	_assert(save_mgr.selected_character_id == "shadow_hunter" and save_mgr.current_profile_name == "QAHero", "Loaded save restores combat style & alias")
	_assert(is_equal_approx(float(prog_mgr.checkpoint_state.get("player_x", 0.0)), 888.0), "Loaded save preserves exact checkpoint X position")
	_assert(int(prog_mgr.checkpoint_state.get("player_health", 0)) == 88, "Loaded save preserves checkpoint HP")
	_assert(unlock_mgr.is_unlocked("inventory"), "Loaded save restores UnlockManager inventory state")
	_assert(prog_mgr.is_secret_map_discovered("secret_1") and not prog_mgr.is_secret_map_discovered("secret_2"), "Loaded save preserves discovered secret_1 and keeps secret_2 hidden")
	_assert(not save_mgr.has_method("import_legacy_java_save_force") and not save_mgr.has_method("import_legacy_dict"), "Legacy Java auto-import methods cleanly removed from SaveManager")

	# Cleanup temporary test slot & restore original profile untouched
	save_mgr.delete_save(qa_slot)
	save_mgr.remembered_username = prev_remembered
	save_mgr.current_profile_id = prev_profile_id
	save_mgr.selected_character_id = prev_char_id
	save_mgr.save_settings()
	save_mgr.ensure_local_profile()

	print("=== RESULTS: %d PASSED, %d FAILED ===" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)
