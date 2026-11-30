extends SceneTree

## Runtime in-tree verification of ECLIPSE: El Último Umbral UI redesign (no characters in Main Menu,
## bottom-left nav, right showcase, animated widgets), distributed 5-zone HUD, unarmed martial combat,
## skin vs weapon separation, distinct world weapons, twin-towers wall navigation, checkpoint resume, & Boss.

var _passes: int = 0
var _failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
		print("[PASS] %s" % msg)
	else:
		_failures += 1
		printerr("[FAIL] %s" % msg)


func _collect_labels_text(node: Node) -> String:
	var acc := ""
	if node is Label:
		acc += (node as Label).text + "\n"
	for c in node.get_children():
		acc += _collect_labels_text(c)
	return acc


func _run() -> void:
	print("=== ECLIPSE RUNTIME GAMEPLAY SUITE ===")
	var prog := root.get_node("ProgressionManager")
	var narr := root.get_node("NarrativeManager")
	var unlock := root.get_node("UnlockManager")
	var game := root.get_node("GameManager")
	var save := root.get_node("SaveManager")

	var prev_profile_id: String = save.current_profile_id
	var prev_remembered: String = save.remembered_username
	var qa_slot := "__qa_runtime_slot"
	save.delete_save(qa_slot)

	# 1. Main Menu UI Composition & Save-State Rules (Zero characters, Zero .dat UI, Left-Bottom Buttons, Right Title)
	save.start_new_campaign(qa_slot, "RuntimeHero", "duelist")
	var menu: Control = load("res://scenes/ui/menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame

	_assert(menu.find_child("AnimatedHero", true, false) == null and menu.find_child("VaneSilhouette", true, false) == null and menu.find_child("ProfileCard", true, false) == null, "Main Menu has ZERO characters or hero cards")
	_assert(menu.find_child("BtnImportJava", true, false) == null, "Main Menu completely removed .dat legacy import UI")
	menu._open_new_game_modal()
	await process_frame
	_assert(menu.opt_new_class.item_count == 10, "New Game form displays all 10 clean Combat Styles")
	menu.new_game_modal.visible = false
	_assert(menu.bottom_left_nav.position.x < 120.0 and menu.bottom_left_nav.position.y > 200.0, "Main Menu buttons anchored in bottom-left region")
	_assert(menu.right_showcase.position.x >= 450.0, "Main Menu ECLIPSE title showcase anchored on right side")

	menu.refresh_menu_state(0)
	_assert(not menu.btn_continue.visible and menu.btn_new_game.visible and menu.btn_settings.visible and menu.btn_exit.visible and not menu.diary_dock.visible, "No-save Main Menu shows ONLY Nueva Partida, Configuración, Salir")

	menu.refresh_menu_state(1)
	_assert(menu.btn_continue.visible and menu.diary_dock.visible, "With-save Main Menu shows Continuar + compact DiaryDock")
	_assert(not menu.btn_inventory.visible and not menu.btn_weapons.visible and not menu.btn_skills.visible and not menu.btn_achievements.visible and not menu.btn_endings.visible, "DiaryDock hides locked systems on fresh New Game")

	unlock.unlock_system("inventory", "", "", true)
	menu.refresh_menu_state(1)
	_assert(menu.btn_inventory.visible and not menu.btn_endings.visible, "UnlockManager reveals Inventory icon without spoiling Endings")
	menu.queue_free()
	await process_frame

	# 2. Confidential Endings Gallery masks locked endings
	narr.reset_all()
	unlock.reset_all()
	narr.confirm_ending_completed("LOOP_ENDING", "", 900)
	var eg: Control = load("res://scenes/ui/endings/endings_gallery.tscn").instantiate()
	root.add_child(eg)
	await process_frame
	var eg_text := _collect_labels_text(eg)
	_assert(("El Bucle Infinito" in eg_text) and ("Final Desconocido" in eg_text) and not ("Unidos hasta el Final" in eg_text) and not ("El Futuro Perfecto" in eg_text), "Endings Gallery reveals discovered ending and masks locked endings")
	eg.queue_free()
	await process_frame

	# 3. Secret Maps Visibility Rules & World Atlas + ItemInspectModal Coverage
	save.start_new_campaign(qa_slot, "RuntimeHero", "duelist")
	var ms_inst: Control = load("res://scenes/ui/maps/map_selection.tscn").instantiate()
	root.add_child(ms_inst)
	await process_frame
	var ms_txt_before := _collect_labels_text(ms_inst)
	_assert(ms_inst.maps_list.get_child_count() == 10 and not ("Archivo de las Voces" in ms_txt_before) and not ("secretos" in ms_txt_before.to_lower()), "MapSelection shows strictly 10 main maps and ZERO hints/slots for undiscovered secret maps")
	narr.discover_note("note_4")
	narr.discover_note("note_4b")
	prog.hospital_terminal_activated = true
	prog.check_secret_map_unlocks()
	await process_frame
	_assert(ms_inst.maps_list.get_child_count() == 11, "MapSelection dynamically reveals secret_1 upon genuine discovery (%d maps)" % ms_inst.maps_list.get_child_count())
	ms_inst.queue_free()
	await process_frame

	# 3b. Item Inspection Modal across Weapons, Armors, Consumables & Relics
	save.set_active_character("shadow_hunter")
	prog.add_item("weapon_oak_bow", 1, true)
	prog.add_item("weapon_eclipse_reaver", 1, true)
	prog.add_item("armor_heavy_plate", 1, true)
	prog.add_item("potion_health_small", 2, true)
	prog.add_item("relic_locket_1", 1, true)
	_assert(not prog.equip_item("weapon_eclipse_reaver", true) and prog.equip_item("weapon_oak_bow", true), "Style weapon compatibility enforces Bow for Cazador de Sombras and blocks incompatible Reaver")
	var inv_scr: Control = load("res://scenes/ui/inventory/inventory_screen.tscn").instantiate()
	root.add_child(inv_scr)
	await process_frame
	var inspect_list: Array[DataModels.ItemData] = [
		prog.items_by_id["weapon_eclipse_reaver"],
		prog.items_by_id["armor_heavy_plate"],
		prog.items_by_id["potion_health_small"],
		prog.items_by_id["relic_locket_1"],
	]
	var prev_armor_id: String = prog.equipped_armor_id
	var modal: ItemInspectModal = inv_scr.open_item_inspection(inspect_list, 0)
	await process_frame
	var modal_rect: Rect2 = modal._modal_panel.get_rect()
	var w_txt := _collect_labels_text(modal)
	_assert(modal_rect.size.x >= 900.0 and modal_rect.size.y >= 500.0 and ("Segadora del Último Eclipse" in w_txt) and ("MEJORA" in w_txt) and ("golpes encadenados" in w_txt), "Inspect Modal opens at ~78%x82% viewport showing full WeaponData moveset & comparison (+MEJORA)")
	modal._on_next()
	await process_frame
	var a_txt := _collect_labels_text(modal)
	_assert(("Coraza Pesada" in a_txt) and modal._armor_preview_box.visible and prog.equipped_armor_id == prev_armor_id, "Inspecting Armor displays live Hero Outfit Preview without mutating equipped armor")
	modal._on_next()
	await process_frame
	var c_txt := _collect_labels_text(modal)
	_assert(("Frasco de Estimulante" in c_txt) and ("no permanente" in c_txt) and ("+35 HP" in c_txt), "Inspecting Consumable shows quantity, heal and distinct consumable specs")
	modal._on_next()
	await process_frame
	var r_txt := _collect_labels_text(modal)
	_assert(("Relicario Materno I" in r_txt) and ("Jardín de los Ausentes" in r_txt), "Inspecting Relic shows lore synergy and activation status")
	modal.close_modal()
	await process_frame
	inv_scr.queue_free()
	await process_frame

	# 3c. Remaining UI Screens mount cleanly
	for sp in [
		"res://scenes/ui/skills/skill_tree.tscn",
		"res://scenes/ui/achievements/achievements_screen.tscn",
		"res://scenes/ui/settings/settings_screen.tscn",
	]:
		var inst: Node = load(sp).instantiate()
		root.add_child(inst)
		await process_frame
		_assert(inst.is_inside_tree(), "UI mounted and rendered frame cleanly: %s" % sp)
		inst.queue_free()
		await process_frame

	# 4. Distributed HUD, Unarmed Combat, Skin vs Weapon Separation & Weapon Switching
	save.start_new_campaign(qa_slot, "RuntimeHero", "duelist")
	game.pending_resume_checkpoint = false
	game.active_level = prog.levels_by_id["map_1_lvl1"]
	var arena1: Node2D = load("res://scenes/maps/main/level_arena.tscn").instantiate()
	root.add_child(arena1)
	for i in range(25):
		await physics_frame

	var player := arena1.get_node("Player") as CharacterBody2D
	var hud := arena1.get_node("GameHUD")
	var entities := arena1.get_node("EntitiesLayer")
	var initial_enemies := get_nodes_in_group("enemies").size()
	_assert(player != null and entities.get_child_count() >= 6 and initial_enemies >= 2, "Extended level spawns player, multi-sector enemies, puzzle seals, collectibles & portal")
	_assert(player.is_on_floor(), "Player stands solidly on TileMapLayer floor collision")
	_assert(arena1._stage_width_tiles >= 96 and arena1._projectile_pool != null, "Campaign level activates 96-tile multi-sector arena and ProjectilePool")

	# 4b. SPACE jump vs S non-jump + Pause jump guard + Double Jump
	var s_ev := InputEventKey.new()
	s_ev.keycode = KEY_S
	s_ev.physical_keycode = KEY_S
	s_ev.pressed = true
	Input.parse_input_event(s_ev)
	await physics_frame
	_assert(player.is_on_floor() and player.velocity.y >= 0.0, "Pressing S NEVER executes jump")
	s_ev.pressed = false
	Input.parse_input_event(s_ev)

	Input.action_press(&"jump")
	await physics_frame
	await physics_frame
	_assert(player.velocity.y < -300.0, "SPACE jump launches hero vertically (%d)" % int(player.velocity.y))
	Input.action_release(&"jump")
	prog.unlocked_skills["exp_3"] = true
	player._jumps_remaining = 1
	Input.action_press(&"jump")
	await physics_frame
	_assert(player.velocity.y < -300.0, "SPACE executes unlocked mid-air double jump")
	Input.action_release(&"jump")
	for _f in range(36):
		await physics_frame
	player._notification(Node.NOTIFICATION_PAUSED)
	Input.action_press(&"jump")
	await physics_frame
	player._notification(Node.NOTIFICATION_UNPAUSED)
	_assert(player._jump_buffer_timer <= 0.001, "Pause-guard clears buffered SPACE jump so unpausing never accidentally jumps")
	Input.action_release(&"jump")

	# 4c. AI Perception, Sound Stimulus & Procedural Telegraph Verification
	var enemies_arr := get_nodes_in_group("enemies")
	if not enemies_arr.is_empty():
		var ai_e := enemies_arr[0]
		ai_e.on_sound_alert(player.global_position, 900.0)
		_assert(ai_e.ai_controller.state in [EnemyAIController.AIState.INVESTIGATE, EnemyAIController.AIState.PURSUE, EnemyAIController.AIState.FLANK], "Enemy AI investigates sound stimulus without wallhack omniscience")

	# Distributed 5-zone HUD assertions
	_assert(hud.top_left_lives.position.x < 100.0 and hud.top_left_lives.position.y < 100.0 and hud.hearts_box.get_child_count() == 3, "HUD Top-Left hosts 3 pixel-art Heart icons")
	_assert(hud.bottom_left_health.position.x < 100.0 and hud.bottom_left_health.position.y > 500.0 and hud.health_bar != null, "HUD Bottom-Left hosts ornamental Health Bar")
	_assert(hud.top_right_pause.position.x > 1000.0 and hud.top_right_pause.position.y < 100.0, "HUD Top-Right hosts compact Pause button")
	_assert(hud.mid_right_hud.position.x > 1000.0 and hud.mid_right_hud.position.y > 180.0 and hud.bottom_right_timer.position.y > 550.0, "HUD Mid-Right & Bottom-Right host Score, Special & Timer cleanly")
	_assert(hud.chapter_intro.visible, "HUD shows temporary Chapter Intro presentation banner on entry")
	_assert(not hud.btn_pause_inv.visible and not hud.btn_pause_skills.visible, "HUD Pause menu hides locked Inventory/Skills initially")

	# Skin vs Weapon separation + Unarmed Martial Arts check
	_assert(not player._has_equipped_weapon() and not player.weapon_sprite.visible and player.anim_sprite.animation.begins_with("unarmed_"), "Unarmed hero renders ZERO weapons and plays unarmed_ sprites")
	save.set_active_character("void_monk")
	player._refresh_appearance()
	_assert(not player._has_equipped_weapon() and not player.weapon_sprite.visible, "Changing Combat Style NEVER grants an unowned weapon")

	var stg3d = arena1.get_node_or_null("Combat3DStage")
	_assert(stg3d != null and not stg3d.is_3d_combat_active(), "Combat3DStage mounted cleanly and inactive before melee hit")

	var foes := get_nodes_in_group("enemies")
	if not foes.is_empty():
		var foe := foes[0] as Node2D
		foe.global_position = player.global_position + Vector2(44.0, 0.0)
		var hp_before := int(foe.health)
		player._fire_attack()
		await process_frame
		_assert(not is_instance_valid(foe) or int(foe.health) < hp_before, "Unarmed punch attack deals real melee damage (%d -> %s)" % [hp_before, str(int(foe.health)) if is_instance_valid(foe) else "0 (defeated)"])
		_assert(stg3d != null and int(stg3d.active_3d_clash_count) >= 1 and stg3d.is_3d_combat_active(), "Valid melee contact triggers Hybrid 3D Close-Quarters Combat clash")
		if is_instance_valid(foe):
			foe.global_position = Vector2(960.0, 610.0)

	# Collect weapon & verify gameplay switch to weapon sprites & ranged/world attack
	prog.add_item("weapon_rusty_blade", 1, false)
	prog.equip_item("weapon_rusty_blade", true)
	_assert(unlock.is_unlocked("weapons") and hud.btn_pause_inv.visible and player.weapon_sprite.visible and player._anim_prefix() == "armed_", "Obtaining & equipping real weapon updates sprites, HUD badge & Pause menu")

	save.set_active_character("shadow_hunter")
	prog.add_item("weapon_oak_bow", 1, true)
	prog.equip_item("weapon_oak_bow", true)
	player._fire_attack()
	await physics_frame
	_assert(arena1._projectile_pool.get_active_count() >= 1, "Equipped ranged weapon (Oak Bow) fires active pooled projectiles")

	# 4d. Contextual Pause Overlay Navigation
	hud.toggle_pause()
	await process_frame
	var ov_inv = hud._open_contextual_overlay(game.SCENE_INVENTORY, true)
	await process_frame
	ov_inv._on_back_pressed()
	await process_frame
	_assert(paused and hud.pause_overlay.visible and is_instance_valid(arena1), "Contextual Navigation preserves exact live paused LevelArena on Pause -> Inventory -> Back")
	paused = false
	hud.pause_overlay.visible = false

	# Mid-level Checkpoint Save & Exact Restore
	player.global_position = Vector2(920.0, 610.0)
	player.health = 75
	arena1._defeated_enemy_indices.append(0)
	var cp: Dictionary = arena1.build_checkpoint_snapshot()
	_assert(save.save_game(cp), "Mid-level manual checkpoint snapshot saves into active slot")
	arena1.queue_free()
	await process_frame

	game.pending_resume_checkpoint = true
	var arena_resume: Node2D = load("res://scenes/maps/main/level_arena.tscn").instantiate()
	root.add_child(arena_resume)
	for i in range(25):
		await physics_frame
	var resumed_player := arena_resume.get_node("Player") as CharacterBody2D
	var resumed_enemies := get_nodes_in_group("enemies").size()
	_assert(absf(resumed_player.global_position.x - 920.0) < 30.0 and resumed_player.health == 75, "Checkpoint resume restores exact player X (%d) and HP (%d)" % [int(resumed_player.global_position.x), resumed_player.health])
	_assert(resumed_enemies == initial_enemies - 1, "Checkpoint resume omits already-defeated enemies (%d -> %d)" % [initial_enemies, resumed_enemies])
	game.pending_resume_checkpoint = false
	arena_resume.queue_free()
	await process_frame

	# 5. Twin Towers Corrected Level Geometry Check in live Arena
	var twin_lvl: DataModels.LevelData = null
	for l: DataModels.LevelData in prog.levels:
		if l.layout_preset == "twin_towers":
			twin_lvl = l
			break
	if twin_lvl != null:
		game.active_level = twin_lvl
		var arena_twin: Node2D = load("res://scenes/maps/main/level_arena.tscn").instantiate()
		root.add_child(arena_twin)
		await process_frame
		var tmap: TileMapLayer = arena_twin.get_node("TileMapLayer")
		var arch_open := tmap.get_cell_source_id(Vector2i(8, 9)) == -1 and tmap.get_cell_source_id(Vector2i(20, 9)) == -1
		var step_exists := tmap.get_cell_source_id(Vector2i(2, 9)) != -1 and tmap.get_cell_source_id(Vector2i(5, 8)) != -1
		_assert(arch_open and step_exists, "Twin Towers has open ground archways and reachable climbing step ledges")
		arena_twin.queue_free()
		await process_frame

	# 6. Boss Arena (map_1_lvl20)
	game.active_level = prog.levels_by_id["map_1_lvl20"]
	var arena_boss: Node2D = load("res://scenes/maps/main/level_arena.tscn").instantiate()
	root.add_child(arena_boss)
	for i in range(25):
		await physics_frame
	var boss_nodes := get_nodes_in_group("bosses")
	var boss_hud := arena_boss.get_node("GameHUD")
	_assert(boss_nodes.size() == 1 and boss_hud.boss_bar_panel.visible, "Boss level spawns active Boss entity and shows HUD BossBar")
	if boss_nodes.size() == 1:
		var b := boss_nodes[0]
		b.take_damage(300, 0.0, true, 120.0)
		_assert(b.current_health == 200, "Boss takes damage & transitions phases cleanly")
	arena_boss.queue_free()
	await process_frame

	# 7. Flagship 4-Phase Boss (boss_10 Vane) + Projectile Pool Stability Check
	game.active_level = prog.levels_by_id["map_10_lvl20"]
	var arena_vane: Node2D = load("res://scenes/maps/main/level_arena.tscn").instantiate()
	root.add_child(arena_vane)
	for _i in range(30):
		await physics_frame
	var vb_nodes := get_nodes_in_group("bosses")
	if vb_nodes.size() == 1:
		var vb := vb_nodes[0]
		_assert(vb._max_phases == 4 and vb._profile.get("movement_style", "") == "chronos_warp", "Vane boss_10 uses unique 4-phase chronos_warp combat profile")
		vb.take_damage(6200, 0.0, true, 0.0)
		_assert(vb._phase == 4, "Vane boss_10 transitions into exclusive Phase 4")
	var bench_start_us := Time.get_ticks_usec()
	for _f in range(120):
		await physics_frame
	var bench_elapsed_ms := float(Time.get_ticks_usec() - bench_start_us) / 1000.0
	var avg_frame_ms := bench_elapsed_ms / 120.0
	var pool_m: Dictionary = arena_vane.get_pacing_telemetry().get("projectile_pool", {})
	print("[BENCHMARK] Vane P4 120 physics frames: total=%.2f ms, avg=%.3f ms/tick, pool_peak=%d/%d" % [bench_elapsed_ms, avg_frame_ms, int(pool_m.get("peak_active", 0)), ProjectilePool.MAX_ACTIVE_PROJECTILES])
	_assert(int(pool_m.get("peak_active", 0)) <= ProjectilePool.MAX_ACTIVE_PROJECTILES, "ProjectilePool caps active projectiles strictly within safe frame budget")
	arena_vane.queue_free()
	await process_frame

	# Cleanup isolated test slot & restore user state cleanly
	save.delete_save(qa_slot)
	save.remembered_username = prev_remembered
	save.current_profile_id = prev_profile_id
	save.save_settings()
	save.ensure_local_profile()

	print("=== RUNTIME RESULTS: %d PASSED, %d FAILED ===" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)
