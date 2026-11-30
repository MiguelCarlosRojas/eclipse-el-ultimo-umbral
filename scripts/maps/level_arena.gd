extends Node2D

## Data-driven 2D Level Arena: builds TileMapLayer terrain, Parallax2D biome backdrop,
## horror lighting & decals, enemies, multi-phase bosses, notes, terminals,
## secret rooms, narrative decisions, and ending triggers.

const SCENE_PROJECTILE := preload("res://scenes/game/projectiles/projectile.tscn")
const SCENE_ENEMY := preload("res://scenes/game/enemies/enemy.tscn")
const SCENE_BOSS := preload("res://scenes/game/bosses/boss.tscn")
const SCENE_COLLECTIBLE := preload("res://scenes/game/collectibles/collectible.tscn")
const Combat3DStageScript := preload("res://scripts/combat/combat_3d_stage.gd")
const LevelStageBuilderScript := preload("res://scripts/maps/level_stage_builder.gd")

const STAGE_WIDTH_TILES := 30 # Legacy baseline minimum (expands to 176-240 tiles via LevelPacingPlanner)
const STAGE_HEIGHT_TILES := 16 # 16 * 64 = 1024 px vertical multi-tier playspace
const TILE_SIZE := 64

@onready var parallax_bg: TextureRect = $Parallax2D/BgTexture
@onready var canvas_modulate: CanvasModulate = $CanvasModulate
@onready var tile_layer: TileMapLayer = $TileMapLayer
@onready var props_layer: Node2D = $PropsLayer
@onready var entities_layer: Node2D = $EntitiesLayer
@onready var projectiles_layer: Node2D = $ProjectilesLayer
@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = $GameHUD
@onready var horror_particles: GPUParticles2D = $Parallax2D/AtmosphereParticles
@onready var vignette_rect: ColorRect = $VignetteCanvas/VignetteRect

var _level: DataModels.LevelData
var _map: DataModels.MapData
var _score: int = 0
var _elapsed: float = 0.0
var _enemies_defeated: int = 0
var _secrets_found: int = 0
var _collectibles_needed: int = 1
var _collectibles_got: int = 0
var _boss_defeated: bool = false
var _level_ended: bool = false
var _pending_decision_id: String = ""
var _defeated_enemy_indices: Array[int] = []
var _collected_item_indices: Array[int] = []
var _stage_geo: Dictionary = {}
var _reachable_tiles: Dictionary = {}
var _pacing_plan: Dictionary = {}
var _stage_width_tiles: int = 96
var _seals_required: int = 1
var _seals_activated: int = 0
var _visited_sectors: Dictionary = {0: true}
var _projectile_pool: ProjectilePool = null
var _combat_3d_stage: Combat3DStage = null
var _switches_activated: int = 0
var _last_sector_announced: int = 0
var _sector_breakdown: Dictionary = {
	"exploration": 0.0,
	"combat": 0.0,
	"obstacles": 0.0,
	"platforming": 0.0,
	"side_quests": 0.0,
	"boss": 0.0,
}


func _ready() -> void:
	_level = GameManager.active_level
	if _level == null:
		_level = ProgressionManager.levels_by_id.get("map_1_lvl1")
	_map = ProgressionManager.maps_by_id.get(_level.map_id)
	_pacing_plan = LevelPacingPlanner.build_level_plan(_level, _map)
	_stage_width_tiles = int(_pacing_plan.get("arena_width_tiles", 96))
	_seals_required = int(_pacing_plan.get("puzzle_seals_required", 0))
	_projectile_pool = ProjectilePool.new(projectiles_layer)
	_combat_3d_stage = Combat3DStageScript.new()
	_combat_3d_stage.name = "Combat3DStage"
	_combat_3d_stage.add_to_group("combat_3d_stage")
	add_child(_combat_3d_stage)

	var resuming := GameManager.pending_resume_checkpoint and bool(ProgressionManager.checkpoint_state.get("in_active_level", false)) and str(ProgressionManager.checkpoint_state.get("level_id", "")) == _level.id
	GameManager.pending_resume_checkpoint = false
	if resuming:
		_restore_checkpoint_metadata(ProgressionManager.checkpoint_state)

	_configure_tileset()
	_configure_biome_and_audio()
	_update_parallax_viewport_coverage()
	ResponsiveLayout.bind_resize(self, _update_parallax_viewport_coverage)
	_build_stage_geometry()
	_spawn_entities()
	_connect_player_and_hud()
	if resuming:
		_apply_checkpoint_player_state(ProgressionManager.checkpoint_state)

	# Sixth Sense skill alerts on ambushes or bosses
	if ProgressionManager.has_skill("exp_4") and _level.boss_level:
		NotificationManager.post("Sexto Sentido", "¡Presencia de Jefe detectada en este sector!", NotificationManager.Category.SKILL)


func _configure_tileset() -> void:
	tile_layer.tile_set = LevelStageBuilderScript.build_tileset(_map, TILE_SIZE)
	tile_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile_layer.modulate = Color.WHITE


func _configure_biome_and_audio() -> void:
	if _map == null:
		return
	var parallax_node := $Parallax2D as Parallax2D
	if parallax_node != null:
		parallax_node.z_index = -100
		parallax_node.scroll_scale = Vector2(0.28, 0.0)
		parallax_node.repeat_size = Vector2(3840.0, 0.0)
		parallax_node.repeat_times = 6
	if ResourceLoader.exists(_map.background):
		var bg_tex := load(_map.background) as Texture2D
		parallax_bg.texture = bg_tex
		parallax_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mirror := parallax_node.get_node_or_null("BgTextureMirror") as TextureRect
		if mirror == null:
			mirror = TextureRect.new()
			mirror.name = "BgTextureMirror"
			mirror.offset_left = 1920.0
			mirror.offset_top = 0.0
			mirror.offset_right = 3840.0
			mirror.offset_bottom = 720.0
			mirror.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mirror.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			mirror.flip_h = true
			parallax_node.add_child(mirror)
			parallax_node.move_child(mirror, 1)
		mirror.texture = bg_tex
		mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parallax_bg.modulate = Color.WHITE
	RenderingServer.set_default_clear_color(_map.tint.darkened(0.65))

	var is_horror := _map.biome in ["hospital", "graveyard", "sanatorium", "archive", "garden", "citadel", "cosmic"]
	var shadows_on := bool(SaveManager.graphics_settings.get("shadows", true))
	canvas_modulate.color = (_map.ambient_light.darkened(0.38) if is_horror else _map.ambient_light.darkened(0.12)) if shadows_on else Color.WHITE
	var effects_on := bool(SaveManager.graphics_settings.get("effects", true)) and not bool(SaveManager.graphics_settings.get("reduce_motion", false))
	horror_particles.emitting = bool(SaveManager.graphics_settings.get("particles", true)) and not bool(SaveManager.graphics_settings.get("reduce_motion", false))
	vignette_rect.visible = is_horror and effects_on

	if _level.boss_level:
		AudioManager.play_music("res://assets/audio/music/boss_theme.wav", 0.5)
	elif not _map.music.is_empty():
		AudioManager.play_music(_map.music, 0.5)
	if not _map.ambient.is_empty():
		AudioManager.play_ambient(_map.ambient)


func _update_parallax_viewport_coverage() -> void:
	var vp := ResponsiveLayout.get_viewport_size(self)
	var parallax_node := $Parallax2D as Parallax2D
	if parallax_node == null:
		return
	var tile_w := maxf(1920.0, vp.x + 256.0)
	var tile_h := maxf(960.0, vp.y + 120.0)
	parallax_node.repeat_size = Vector2(tile_w * 2.0, 0.0)
	if is_instance_valid(parallax_bg):
		parallax_bg.offset_left = 0.0
		parallax_bg.offset_top = 0.0
		parallax_bg.offset_right = tile_w
		parallax_bg.offset_bottom = tile_h
	var mirror := parallax_node.get_node_or_null("BgTextureMirror") as TextureRect
	if mirror != null:
		mirror.offset_left = tile_w
		mirror.offset_top = 0.0
		mirror.offset_right = tile_w * 2.0
		mirror.offset_bottom = tile_h
	if is_instance_valid(horror_particles):
		horror_particles.position = Vector2(vp.x * 0.5, vp.y * 0.45)
		var mat := horror_particles.process_material as ParticleProcessMaterial
		if mat != null:
			mat.emission_box_extents = Vector3(tile_w * 0.5, tile_h * 0.5, 1.0)


func _build_stage_geometry() -> void:
	tile_layer.clear()
	tile_layer.add_to_group("world")

	var rng := RandomNumberGenerator.new()
	rng.seed = _level.platform_seed

	var biome_str := _map.biome if _map != null else _level.biome
	_stage_geo = LevelNavigationValidator.generate_stage_cells(
		_level.layout_preset,
		not _level.note_id.is_empty(),
		not _level.special_item_id.is_empty(),
		_stage_width_tiles,
		biome_str
	)
	_reachable_tiles = LevelNavigationValidator.compute_reachable_stand_tiles(_stage_geo["solid"], Vector2i(2, 9), _stage_width_tiles)

	for c: Vector2i in _stage_geo["floor"]:
		tile_layer.set_cell(c, 0, Vector2i(0, 0))
	for c: Vector2i in _stage_geo["walls"]:
		tile_layer.set_cell(c, 0, Vector2i(1, 0))
	for c: Vector2i in _stage_geo["platforms"]:
		tile_layer.set_cell(c, 0, Vector2i(2, 0))

	var on_switch := func(_sid: String) -> void:
		_switches_activated += 1
		_score += 250
		_sector_breakdown["obstacles"] += 8.0
		AudioManager.play_sfx("res://assets/audio/sound_effects/door_open.wav")
		FloatingText.spawn(self, player.global_position, "¡COMPUERTA ABIERTA!", Color(0.32, 0.95, 0.62), true)
	var on_trap := func(_k: String) -> void:
		_sector_breakdown["obstacles"] += 2.5
	LevelStageBuilderScript.spawn_obstacles(
		entities_layer,
		_stage_geo,
		_reachable_tiles,
		_stage_width_tiles,
		TILE_SIZE,
		biome_str,
		12 + _level.difficulty * 2,
		on_switch,
		on_trap
	)

	# Add rich biome scenery in PropsLayer (behind combat foreground so action stays 100% legible)
	props_layer.z_index = -1
	LevelStageBuilderScript.populate_biome_scenery(self, props_layer, _map, _reachable_tiles, _stage_width_tiles, TILE_SIZE, rng)


func _spawn_entities() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _level.platform_seed + 77

	player.global_position = Vector2(128.0, 610.0)
	var is_dark := _map != null and _map.biome in ["hospital", "graveyard", "sanatorium", "archive", "citadel"]
	player.set_stage_limits(_stage_width_tiles * TILE_SIZE, STAGE_HEIGHT_TILES * TILE_SIZE, is_dark)
	player.ice_slippery = bool(_pacing_plan.get("ice_friction_enabled", false))

	var b_str := _map.biome if _map != null else _level.biome
	var coord_val := float(_pacing_plan.get("ai_coordination", 0.25))

	var width_px := float(_stage_width_tiles * TILE_SIZE)
	var sec_cnt := maxi(1, int(_pacing_plan.get("sector_count", 9)))

	# Enemies distributed across Sector I .. Sector 12 tactical squads & ambushes
	if not _level.boss_level:
		var wing_extra := clampi(sec_cnt - 2, 4, 10) if _stage_width_tiles >= 60 else 0
		var total_enemies := _level.enemy_count + wing_extra
		for i in range(total_enemies):
			if i in _defeated_enemy_indices:
				continue
			var arch := _level.enemy_types[i % maxi(1, _level.enemy_types.size())]
			var ex := 360.0 + float(i) * (1350.0 / float(maxi(1, _level.enemy_count)))
			if _stage_width_tiles >= 60 and i >= _level.enemy_count:
				var widx := i - _level.enemy_count
				var span_outer := maxf(1800.0, width_px - 2500.0)
				ex = 2050.0 + float(widx + 0.5) * (span_outer / float(maxi(1, wing_extra)))
			var raw_ey := 310.0 if arch == "wraith" else (580.0 if (i % 3 != 1) else 390.0)
			var ground_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(ex, raw_ey), _stage_width_tiles)
			var ey := maxf(160.0, ground_pos.y - 120.0) if arch == "wraith" else ground_pos.y
			var en := SCENE_ENEMY.instantiate()
			en.setup(arch, Vector2(ground_pos.x, ey), maxf(160.0, ground_pos.x - 240.0), minf(width_px - 140.0, ground_pos.x + 240.0), _level.enemy_speed, _level.difficulty, i)
			if en.has_method("setup_context"):
				en.setup_context(b_str, coord_val, _level.platform_seed + i * 31)
			en.enemy_died.connect(_on_enemy_died)
			en.shoot_requested.connect(_on_enemy_shoot)
			if en.has_signal("shoot_procedural_requested"):
				en.shoot_procedural_requested.connect(_on_procedural_shoot)
			entities_layer.add_child(en)
	else:
		var bdata: DataModels.BossData = ProgressionManager.bosses_by_id.get(_level.boss_id, null)
		if bdata != null:
			var boss := SCENE_BOSS.instantiate()
			boss.setup(bdata, Vector2(1260.0, 260.0), 260.0, float(_stage_width_tiles * TILE_SIZE) - 240.0)
			boss.health_changed.connect(hud.update_boss_bar)
			boss.defeated.connect(_on_boss_defeated)
			boss.shoot_requested.connect(_on_enemy_shoot)
			if boss.has_signal("shoot_procedural_requested"):
				boss.shoot_procedural_requested.connect(_on_procedural_shoot)
			if boss.has_signal("phase_transition_started"):
				boss.phase_transition_started.connect(func(bd: DataModels.BossData, new_p: int, ptitle: String) -> void:
					if _combat_3d_stage != null:
						_combat_3d_stage.trigger_boss_phase_transformation(boss, bd, new_p, ptitle)
					if player != null and "_invuln_timer" in player:
						player._invuln_timer = maxf(player._invuln_timer, 2.0)
				)
			if boss.has_signal("boss_attack_executed"):
				boss.boss_attack_executed.connect(func(ex_kind: String) -> void:
					if _combat_3d_stage != null:
						_combat_3d_stage.notify_boss_3d_attack(ex_kind)
				)
			entities_layer.add_child(boss)
			hud.show_boss_bar(bdata.name, bdata.title)
			NotificationManager.post("¡Jefe descubierto!", bdata.name, NotificationManager.Category.ACHIEVEMENT, true)

	# Starter discovery pickups in Level 1 (triggers first Inventory + first Weapon unlock!)
	if _level.id == "map_1_lvl1":
		if not ProgressionManager.has_item("potion_health_small") and not (-100 in _collected_item_indices):
			var st_pot := SCENE_COLLECTIBLE.instantiate()
			st_pot.setup(st_pot.Kind.HEALTH, Vector2(280.0, 595.0), "starter_potion", "", -100)
			st_pot.collected.connect(_on_collectible_triggered)
			entities_layer.add_child(st_pot)
		if not ProgressionManager.has_item("weapon_rusty_blade") and not (-101 in _collected_item_indices):
			var st_weap := SCENE_COLLECTIBLE.instantiate()
			st_weap.setup(st_weap.Kind.STARTER_WEAPON, Vector2(440.0, 595.0), "weapon_rusty_blade", "", -101)
			st_weap.collected.connect(_on_collectible_triggered)
			entities_layer.add_child(st_weap)
	elif has_node("/root/WeaponManager") and ((_level.level_number == 5 and _map != null and not _map.secret) or (_level.level_number == 2 and _map != null and _map.secret)):
		# Signature World Weapon Shrine reachable inside every chapter & secret world
		var sig_w := str(get_node("/root/WeaponManager").get_world_weapon_id(_level.map_id))
		if not sig_w.is_empty() and not ProgressionManager.has_item(sig_w) and not (-105 in _collected_item_indices):
			var wpos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(960.0, 460.0))
			var w_shrine := SCENE_COLLECTIBLE.instantiate()
			w_shrine.setup(w_shrine.Kind.STARTER_WEAPON, wpos, sig_w, "", -105)
			w_shrine.collected.connect(_on_collectible_triggered)
			entities_layer.add_child(w_shrine)

	# Collectibles (snapped cleanly to physics-validated reachable surfaces across full stage span!)
	_collectibles_needed = maxi(1, _level.collectible_count - 1) if not _level.boss_level else 0
	var base_cx := 620.0 if _level.id == "map_1_lvl1" else 420.0
	var span_cx := maxf(1120.0, width_px - 1050.0) if _stage_width_tiles >= 60 else (1120.0 if _level.id == "map_1_lvl1" else 1320.0)
	for i in range(_level.collectible_count):
		if i in _collected_item_indices:
			continue
		var col := SCENE_COLLECTIBLE.instantiate()
		var cx := base_cx + float(i) * (span_cx / float(maxi(1, _level.collectible_count)))
		var cy := 580.0 if i % 2 == 0 else 410.0
		var snapped := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(cx, cy), _stage_width_tiles)
		var kind := CollectibleKind(i)
		var pay := "serum" if (_level.level_number >= 5 and i == 0) else ""
		col.setup(kind, snapped, pay, "", i)
		col.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(col)

	# Mid-level & Outer Sector Checkpoints
	if not _level.boss_level:
		var cp_ratios := [0.28, 0.56, 0.82] if _stage_width_tiles >= 60 else [0.50]
		for cpi in range(cp_ratios.size()):
			var cp_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(width_px * float(cp_ratios[cpi]), 592.0), _stage_width_tiles)
			var cp := SCENE_COLLECTIBLE.instantiate()
			cp.setup(cp.Kind.CHECKPOINT, cp_pos, "cp_%d" % cpi, "", -200 - cpi)
			cp.collected.connect(_on_collectible_triggered)
			entities_layer.add_child(cp)

	# Secret Room / Note / Special Item / Terminal / Morgue Door (distributed across deep alcoves!)
	if not _level.note_id.is_empty():
		var note_x := width_px * 0.48 if _stage_width_tiles >= 60 else 1580.0
		var note_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(note_x, 360.0), _stage_width_tiles)
		var note_col := SCENE_COLLECTIBLE.instantiate()
		note_col.setup(note_col.Kind.NOTE, note_pos, _level.note_id)
		note_col.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(note_col)

	if not _level.special_item_id.is_empty() and not ProgressionManager.has_item(_level.special_item_id):
		var sp_x := width_px * 0.72 if _stage_width_tiles >= 60 else 960.0
		var sp_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(sp_x, 340.0), _stage_width_tiles)
		var sp_col := SCENE_COLLECTIBLE.instantiate()
		sp_col.setup(sp_col.Kind.SPECIAL_ITEM, sp_pos, _level.special_item_id)
		sp_col.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(sp_col)

	if _level.has_hidden_terminal:
		var term_x := width_px * 0.86 if _stage_width_tiles >= 60 else 1740.0
		var term_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(term_x, 580.0), _stage_width_tiles)
		var term := SCENE_COLLECTIBLE.instantiate()
		term.setup(term.Kind.TERMINAL, term_pos, "hospital_terminal")
		term.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(term)

	if _level.has_morgue_door:
		var door_x := width_px * 0.88 if _stage_width_tiles >= 60 else 1740.0
		var door_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(door_x, 580.0), _stage_width_tiles)
		var door := SCENE_COLLECTIBLE.instantiate()
		door.setup(door.Kind.MORGUE_DOOR, door_pos, "morgue_door")
		door.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(door)

	# Multi-sector puzzle rune seals & lore shrine across full width
	if not _level.boss_level and _stage_width_tiles >= 60:
		var lore_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(width_px * 0.64, 300.0), _stage_width_tiles)
		var lore := SCENE_COLLECTIBLE.instantiate()
		lore.setup(lore.Kind.LORE_SHRINE, lore_pos, _level.id)
		lore.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(lore)

		var seal_ratios := [0.25, 0.52, 0.78]
		for s_i in range(_seals_required):
			var seal_idx := -300 - s_i
			if seal_idx in _collected_item_indices:
				continue
			var spos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(width_px * float(seal_ratios[s_i % seal_ratios.size()]), 400.0), _stage_width_tiles)
			var seal := SCENE_COLLECTIBLE.instantiate()
			seal.setup(seal.Kind.PUZZLE_SEAL, spos, "seal_%d" % (s_i + 1), "", seal_idx)
			seal.collected.connect(_on_collectible_triggered)
			entities_layer.add_child(seal)

	# Exit Portal (available on normal levels once fragments gathered & puzzle seals activated)
	if not _level.boss_level:
		var port_x := float((_stage_width_tiles - 3) * TILE_SIZE)
		var port_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(_reachable_tiles, Vector2(port_x, 580.0), _stage_width_tiles)
		var portal := SCENE_COLLECTIBLE.instantiate()
		portal.setup(portal.Kind.EXIT_PORTAL, port_pos, "exit")
		portal.collected.connect(_on_collectible_triggered)
		entities_layer.add_child(portal)

	if not _level.secret_room_id.is_empty():
		NarrativeManager.visit_secret_room(_level.secret_room_id)

	if not _level.decision_id.is_empty() and NarrativeManager.get_decision_choice(_level.decision_id) == 0:
		_pending_decision_id = _level.decision_id


func CollectibleKind(idx: int) -> int:
	if _level != null and _level.id == "map_1_lvl1":
		return 1 if idx == 0 else (0 if idx % 3 == 2 else 1)
	return 0 if idx == 0 else 1 # 0=HEALTH, 1=STRAWBERRY


func _connect_player_and_hud() -> void:
	hud.set_level_info(_level)
	player.health_changed.connect(hud.update_health)
	player.special_cooldown_changed.connect(hud.update_special_cooldown)
	player.invulnerability_changed.connect(hud.set_invulnerable)
	player.player_died_all_lives.connect(_on_player_game_over)
	player.shoot_requested.connect(_on_player_shoot)
	player.special_shockwave_requested.connect(_on_player_shockwave)

	hud.retry_requested.connect(func() -> void: GameManager.start_level(_level))
	hud.next_level_requested.connect(_on_next_level_requested)
	hud.save_requested.connect(_on_manual_save_requested)
	hud.decision_made.connect(_on_decision_resolved)
	hud.update_health(player.health, player.max_health, player.lives)


func _restore_checkpoint_metadata(cp: Dictionary) -> void:
	_score = int(cp.get("score", 0))
	_elapsed = float(cp.get("elapsed", 0.0))
	_collectibles_got = int(cp.get("collectibles_got", 0))
	_enemies_defeated = int(cp.get("enemies_defeated", 0))
	_seals_activated = int(cp.get("seals_activated", 0))
	_defeated_enemy_indices.clear()
	for idx in cp.get("defeated_enemy_indices", []):
		_defeated_enemy_indices.append(int(idx))
	_collected_item_indices.clear()
	for cidx in cp.get("collected_item_indices", []):
		_collected_item_indices.append(int(cidx))


func _apply_checkpoint_player_state(cp: Dictionary) -> void:
	var px := float(cp.get("player_x", 128.0))
	var py := float(cp.get("player_y", 610.0))
	player.global_position = Vector2(px, py)
	player.health = clampi(int(cp.get("player_health", player.max_health)), 1, player.max_health)
	player.lives = clampi(int(cp.get("player_lives", 3)), 1, 9)
	player.health_changed.emit(player.health, player.max_health, player.lives)
	FloatingText.spawn(self, player.global_position, "PARTIDA RESTAURADA", Color(0.95, 0.78, 0.36), true)


func build_checkpoint_snapshot() -> Dictionary:
	return {
		"in_active_level": true,
		"level_id": _level.id if _level != null else "map_1_lvl1",
		"player_x": player.global_position.x,
		"player_y": player.global_position.y,
		"player_health": player.health,
		"player_lives": player.lives,
		"score": _score,
		"elapsed": _elapsed,
		"collectibles_got": _collectibles_got,
		"enemies_defeated": _enemies_defeated,
		"seals_activated": _seals_activated,
		"defeated_enemy_indices": _defeated_enemy_indices.duplicate(),
		"collected_item_indices": _collected_item_indices.duplicate(),
	}


func _on_manual_save_requested() -> void:
	if _level_ended:
		return
	if SaveManager.save_game(build_checkpoint_snapshot()):
		NotificationManager.post("Partida Guardada", "Posición, salud y estado del sector almacenados.", NotificationManager.Category.LEVEL_MAP, false, "manual_save", 1200)


func _process(delta: float) -> void:
	if _level_ended:
		return
	_elapsed += delta
	ProgressionManager.play_time_seconds += delta
	if player != null and not _pacing_plan.is_empty():
		var sec_cnt := maxi(1, int(_pacing_plan.get("sector_count", 9)))
		var stage_px := float(_stage_width_tiles * TILE_SIZE)
		var sec_idx := clampi(int(player.global_position.x / (stage_px / float(sec_cnt))), 0, sec_cnt - 1)
		_visited_sectors[sec_idx] = true
		if sec_idx > _last_sector_announced:
			_last_sector_announced = sec_idx
			var phases: Array = _pacing_plan.get("phases", [])
			if sec_idx < phases.size():
				var pinfo: Dictionary = phases[sec_idx]
				NotificationManager.post("Sector %d/%d" % [sec_idx + 1, sec_cnt], str(pinfo.get("name", "")), NotificationManager.Category.LEVEL_MAP, false, "sec_%d" % sec_idx, 1800)

		if _level.boss_level:
			_sector_breakdown["boss"] += delta
		else:
			var in_combat := false
			for en in get_tree().get_nodes_in_group("enemies"):
				if en is Node2D and is_instance_valid(en) and en.global_position.distance_to(player.global_position) <= 380.0:
					in_combat = true
					break
			if in_combat:
				_sector_breakdown["combat"] += delta
			elif not player.is_on_floor() or absf(player.velocity.y) > 45.0:
				_sector_breakdown["platforming"] += delta
			else:
				_sector_breakdown["exploration"] += delta
	hud.update_score_time(_score, int(_elapsed), _level.par_time_seconds, _level.is_time_trial)


func get_pacing_telemetry() -> Dictionary:
	var sec_cnt := maxi(1, int(_pacing_plan.get("sector_count", 9)))
	var tel := LevelPacingPlanner.estimate_telemetry_summary(_elapsed, _visited_sectors.size(), sec_cnt, _sector_breakdown)
	tel["switches_activated"] = _switches_activated
	tel["planned_duration_minutes"] = int(_pacing_plan.get("planned_duration_minutes", 90))
	tel["width_tiles"] = _stage_width_tiles
	tel["height_tiles"] = STAGE_HEIGHT_TILES
	if _projectile_pool != null:
		tel["projectile_pool"] = _projectile_pool.get_pool_metrics()
	return tel


func _notify_enemies_noise(pos: Vector2, radius: float) -> void:
	for en in get_tree().get_nodes_in_group("enemies"):
		if en != null and is_instance_valid(en) and en.has_method("on_sound_alert"):
			en.on_sound_alert(pos, radius)


func _on_player_shoot(pos: Vector2, vel: Vector2, damage: int, tint: Color, is_crit: bool, stun: float, status_effect: String = "", lifesteal: int = 0, breaks_shield: bool = false) -> void:
	var p := _projectile_pool.acquire() if _projectile_pool != null else SCENE_PROJECTILE.instantiate()
	if p == null:
		return
	if _projectile_pool == null:
		projectiles_layer.add_child(p)
	p.setup(pos, vel, damage, true, tint, is_crit, stun, status_effect, lifesteal, breaks_shield)
	_notify_enemies_noise(pos, 460.0)


func _on_player_shockwave(pos: Vector2, damage: int) -> void:
	_notify_enemies_noise(pos, 580.0)
	for en in get_tree().get_nodes_in_group("enemies"):
		if en is Node2D and en.global_position.distance_to(pos) <= 260.0 and en.has_method("take_damage"):
			en.take_damage(damage, 0.8, true)
	for b in get_tree().get_nodes_in_group("bosses"):
		if b is Node2D and b.global_position.distance_to(pos) <= 260.0 and b.has_method("take_damage"):
			b.take_damage(damage, 0.0, true)


func _on_enemy_shoot(pos: Vector2, vel: Vector2, damage: int) -> void:
	var p := _projectile_pool.acquire() if _projectile_pool != null else SCENE_PROJECTILE.instantiate()
	if p == null:
		return
	if _projectile_pool == null:
		projectiles_layer.add_child(p)
	p.setup(pos, vel, damage, false)


func _on_procedural_shoot(pos: Vector2, vel: Vector2, damage: int, tint: Color, status_effect: String, traj: String, bounces: int, homing: float, area_mult: float = 1.0) -> void:
	var p := _projectile_pool.acquire() if _projectile_pool != null else SCENE_PROJECTILE.instantiate()
	if p == null:
		return
	if _projectile_pool == null:
		projectiles_layer.add_child(p)
	p.setup(pos, vel, damage, false, tint, false, 0.0, status_effect, 0, false, traj, bounces, homing, 0.0, area_mult)


func _on_enemy_died(enemy_node: Node2D) -> void:
	_enemies_defeated += 1
	_score += 100
	ProgressionManager.enemies_defeated_total += 1
	ProgressionManager.unlock_achievement("ach_first_step")
	if "spawn_index" in enemy_node and int(enemy_node.spawn_index) >= 0:
		_defeated_enemy_indices.append(int(enemy_node.spawn_index))
	var kill_heal := int(round(ProgressionManager.get_skill_effect("kill_heal_hp")))
	if kill_heal > 0 and player != null and player.has_method("heal"):
		player.heal(kill_heal)
		FloatingText.spawn(self, player.global_position - Vector2(0, 22), "+%d HP" % kill_heal, Color(0.32, 0.94, 0.56))
	# Enemy drop chance (35% heal potion / berry)
	if randf() < 0.35 and is_instance_valid(enemy_node):
		var drop := SCENE_COLLECTIBLE.instantiate()
		drop.setup(drop.Kind.HEALTH, enemy_node.global_position + Vector2(0, -10), "", "", -999)
		drop.collected.connect(_on_collectible_triggered)
		entities_layer.call_deferred("add_child", drop)


func _on_boss_defeated(boss_data: DataModels.BossData) -> void:
	_boss_defeated = true
	_enemies_defeated += 1
	_score += 2500
	ProgressionManager.record_boss_defeated(boss_data.id)
	_try_finish_level()


func _on_collectible_triggered(kind_str: String, payload: String, spawn_index: int = -1) -> void:
	if spawn_index >= -150 and spawn_index != -999 and not (spawn_index in _collected_item_indices):
		_collected_item_indices.append(spawn_index)
	match kind_str:
		"HEALTH":
			_collectibles_got += 1
			_score += 120
			player.heal(35 if payload == "serum" else 25)
			if payload == "starter_potion":
				ProgressionManager.add_item("potion_health_small", 1, false)
			FloatingText.spawn(self, player.global_position, "+HP", Color(0.28, 0.92, 0.54), false)
			AudioManager.play_sfx("res://assets/audio/sound_effects/collect.wav")
		"STRAWBERRY":
			_collectibles_got += 1
			_score += 150
			AudioManager.play_sfx("res://assets/audio/sound_effects/collect.wav")
			if _collectibles_got >= _collectibles_needed and not _level.boss_level:
				NotificationManager.post("¡Objetivo cumplido!", "Dirígete al Portal de Salida o sigue explorando.", NotificationManager.Category.LEVEL_MAP, false, "portal_ready", 4000)
		"STARTER_WEAPON":
			var wid := payload if not payload.is_empty() else "weapon_rusty_blade"
			ProgressionManager.add_item(wid, 1, false)
			ProgressionManager.equip_item(wid, true)
			_score += 200
			FloatingText.spawn(self, player.global_position, "¡ARMA OBTENIDA!", Color(0.96, 0.78, 0.32), true)
			AudioManager.play_sfx("res://assets/audio/sound_effects/secret_unlock.wav")
			SaveManager.save_game(build_checkpoint_snapshot())
		"CHECKPOINT":
			FloatingText.spawn(self, player.global_position, "PUNTO DE CONTROL ✓", Color(0.96, 0.78, 0.32), true)
			AudioManager.play_sfx("res://assets/audio/sound_effects/collect.wav")
			SaveManager.save_game(build_checkpoint_snapshot())
			NotificationManager.post("Punto de Control", "Progreso guardado automáticamente en este sector.", NotificationManager.Category.LEVEL_MAP)
		"NOTE":
			_secrets_found += 1
			_score += 500
			_sector_breakdown["side_quests"] += 15.0
			if player.has_method("play_interact_pose"):
				player.play_interact_pose()
			var note := NarrativeManager.discover_note(payload)
			if not note.is_empty():
				hud.show_note(note)
		"SPECIAL_ITEM":
			_secrets_found += 1
			_score += 750
			_sector_breakdown["side_quests"] += 20.0
			if player.has_method("play_interact_pose"):
				player.play_interact_pose()
			ProgressionManager.add_item(payload, 1, false)
			SaveManager.save_game(build_checkpoint_snapshot())
		"TERMINAL":
			_sector_breakdown["side_quests"] += 25.0
			if player.has_method("play_interact_pose"):
				player.play_interact_pose()
			if not ProgressionManager.hospital_terminal_activated:
				ProgressionManager.hospital_terminal_activated = true
				AudioManager.play_sfx("res://assets/audio/sound_effects/secret_unlock.wav")
				NotificationManager.post("Terminal Activada", "Los registros de San Vesper han sido descifrados.", NotificationManager.Category.SECRET, true)
				ProgressionManager.check_secret_map_unlocks()
		"MORGUE_DOOR":
			_sector_breakdown["side_quests"] += 25.0
			if player.has_method("play_interact_pose"):
				player.play_interact_pose()
			if ProgressionManager.has_item("key_rusty_mine"):
				if not ProgressionManager.morgue_door_opened:
					ProgressionManager.morgue_door_opened = true
					AudioManager.play_sfx("res://assets/audio/sound_effects/door_open.wav")
					NotificationManager.post("Acceso a la Morgue", "Has usado la Llave Enmohecida.", NotificationManager.Category.SECRET, true)
					ProgressionManager.check_secret_map_unlocks()
			else:
				NotificationManager.post("Puerta Cerrada", "Necesitas la Llave Enmohecida de las Minas del Silencio.", NotificationManager.Category.NARRATIVE)
		"PUZZLE_SEAL":
			_seals_activated += 1
			_score += 350
			_sector_breakdown["obstacles"] += 12.0
			AudioManager.play_sfx("res://assets/audio/sound_effects/secret_unlock.wav")
			FloatingText.spawn(self, player.global_position, "SELLO %d/%d ✓" % [_seals_activated, maxi(1, _seals_required)], Color(0.32, 0.86, 1.0), true)
			NotificationManager.post("Sello Rúnico Activado", "Sellos del sector: %d / %d" % [_seals_activated, maxi(1, _seals_required)], NotificationManager.Category.LEVEL_MAP)
		"LORE_SHRINE":
			_secrets_found += 1
			_score += 450
			_sector_breakdown["side_quests"] += 15.0
			AudioManager.play_sfx("res://assets/audio/sound_effects/collect.wav")
			NotificationManager.post("Registro del Sector", "Exploración documental completada (%s)." % str(_pacing_plan.get("hazard_name", "")), NotificationManager.Category.NARRATIVE)
		"EXIT_PORTAL":
			if _collectibles_got >= _collectibles_needed and _seals_activated >= _seals_required:
				_try_finish_level()
			elif _seals_activated < _seals_required:
				NotificationManager.post("Sello Rúnico Incompleto", "Activa los sellos del sector (%d/%d) antes de salir." % [_seals_activated, _seals_required], NotificationManager.Category.LEVEL_MAP)
			else:
				NotificationManager.post("Portal Sellado", "Recoge al menos %d/%d fragmentos antes de salir." % [_collectibles_got, _collectibles_needed], NotificationManager.Category.LEVEL_MAP)


func _try_finish_level() -> void:
	if _level_ended:
		return
	if not _pending_decision_id.is_empty():
		var dec: Dictionary = NarrativeManager.decisions_by_id.get(_pending_decision_id, {})
		if not dec.is_empty():
			hud.show_decision(dec)
			return
	_complete_and_show_victory()


func _on_decision_resolved(_decision_id: String, _option: int) -> void:
	_pending_decision_id = ""
	_complete_and_show_victory()


func _complete_and_show_victory() -> void:
	_level_ended = true
	if is_instance_valid(player) and player.has_method("play_victory_pose"):
		player.play_victory_pose()
	var elapsed_int := maxi(1, int(round(_elapsed)))
	var stars := 1
	if elapsed_int <= _level.par_time_seconds:
		stars += 1
	if _secrets_found > 0 or _enemies_defeated >= _level.enemy_count or _boss_defeated:
		stars += 1
	stars = mini(3, stars)

	if float(player.health) / float(maxi(1, player.max_health)) <= 0.10:
		ProgressionManager.unlock_achievement("ach_survivor")

	ProgressionManager.complete_level(_level.id, stars, elapsed_int, _score, _enemies_defeated)

	# Trigger Ending evaluation on Final Bosses (confirmed upon cutscene completion)
	if _level.boss_id in ["boss_10", "secret_boss_5"]:
		var ending_res := NarrativeManager.evaluate_ending(false)
		SaveManager.save_game()
		var ed: DataModels.EndingData = NarrativeManager.endings_by_id.get(str(ending_res["type"]), null)
		if ed != null:
			GameManager.play_cutscene(ed.cutscene_id, GameManager.SCENE_ENDINGS, ending_res)
			return

	var map_name := _map.name if _map != null else _level.map_id
	hud.show_victory(map_name, _level, elapsed_int, _score, _enemies_defeated, _secrets_found, stars)


func _on_next_level_requested() -> void:
	var next_id := "%s_lvl%d" % [_level.map_id, _level.level_number + 1]
	var next_lvl: DataModels.LevelData = ProgressionManager.levels_by_id.get(next_id, null)
	if next_lvl != null:
		GameManager.start_level(next_lvl)
	else:
		GameManager.change_scene(GameManager.SCENE_MAPS)


func _on_player_game_over() -> void:
	if _level_ended:
		return
	_level_ended = true
	hud.show_game_over(int(round(_elapsed)), _enemies_defeated, _level.reward_exp / 4, player.lives)
