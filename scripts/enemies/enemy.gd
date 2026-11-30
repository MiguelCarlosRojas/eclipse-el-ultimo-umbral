extends CharacterBody2D

## Enemy AI supporting 4 anatomically distinct archetypes (scout, turret, wraith, sentinel)
## powered by EnemyAIController (LoS perception, sound memory, squad alerts, biome tactics)
## and ProceduralAttackEngine (>= 1,000,000 real executable combinations per archetype).

const TelegraphFXScript := preload("res://scripts/combat/telegraph_fx.gd")
const HazardZoneFXScript := preload("res://scripts/combat/hazard_zone_fx.gd")
const SummonedWispFXScript := preload("res://scripts/combat/summoned_wisp_fx.gd")

signal enemy_died(enemy: Node2D)
signal shoot_requested(pos: Vector2, vel: Vector2, damage: int)
signal shoot_procedural_requested(pos: Vector2, vel: Vector2, damage: int, tint: Color, status_effect: String, traj: String, bounces: int, homing: float, area_mult: float)
signal attack_executed(spec: ProceduralAttackEngine.AttackSpec)

var archetype: String = "scout"
var biome: String = "forest"
var difficulty: float = 1.0
var spawn_index: int = -1
var max_health: int = 35
var health: int = 35
var move_speed: float = 110.0
var contact_damage: int = 12
var patrol_min_x: float = 60.0
var patrol_max_x: float = 1100.0
var ai_controller: EnemyAIController = EnemyAIController.new()

var _dir: float = 1.0
var _stun_timer: float = 0.0
var _shoot_timer: float = 1.25
var _telegraph_timer: float = 0.0
var _dash_timer: float = 0.0
var _counter_timer: float = 0.0
var _pending_spec: ProceduralAttackEngine.AttackSpec = null
var _active_spec: ProceduralAttackEngine.AttackSpec = null
var _step_queue: Array[Dictionary] = []
var _pending_followup_spec: ProceduralAttackEngine.AttackSpec = null
var _attack_anim_timer: float = 0.0
var _shield_cycle: float = 0.0
var _shield_active: bool = false
var _knockback_vx: float = 0.0
var _hover_phase: float = 0.0
var _chill_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick: float = 0.0
var _dead: bool = false

# Live telemetry for gameplay QA audits
var executed_attack_count: int = 0
var executed_signatures: Dictionary = {}
var executed_executors: Dictionary = {}
var executed_anims: Dictionary = {}

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hp_bar: ProgressBar = $HPBar


func setup(p_archetype: String, pos: Vector2, min_x: float, max_x: float, speed: float, p_difficulty: float, p_index: int = -1) -> void:
	archetype = p_archetype
	spawn_index = p_index
	global_position = pos
	patrol_min_x = min_x
	patrol_max_x = max_x
	move_speed = speed
	difficulty = p_difficulty
	max_health = int(round((34.0 + difficulty * 12.0) * (1.55 if archetype == "sentinel" else 1.0)))
	health = max_health
	contact_damage = int(round(10.0 + difficulty * 3.0))
	ai_controller.configure(archetype, biome, difficulty, clampf(0.15 + difficulty * 0.05, 0.15, 0.95), maxi(1, p_index + 37))
	if is_inside_tree():
		_apply_archetype()
	else:
		ready.connect(_apply_archetype, CONNECT_ONE_SHOT)


func setup_context(p_biome: String, p_coordination: float, p_seed: int) -> void:
	biome = p_biome
	ai_controller.configure(archetype, biome, difficulty, p_coordination, p_seed)


func _apply_archetype() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2

	var sf := SpriteFrames.new()
	var anim_specs := {
		"idle": {"fps": 4.0, "loop": true},
		"move": {"fps": 7.0, "loop": true},
		"telegraph": {"fps": 8.0, "loop": true},
		"attack": {"fps": 8.0, "loop": false},
		"melee_strike": {"fps": 12.0, "loop": false},
		"ranged_cast": {"fps": 9.0, "loop": false},
		"dash_lunge": {"fps": 12.0, "loop": false},
		"special_cast": {"fps": 10.0, "loop": false},
		"counter_stance": {"fps": 6.0, "loop": true},
	}

	var p0 := "res://assets/images/enemies/enemy_%s_0.png" % archetype
	var p1 := "res://assets/images/enemies/enemy_%s_1.png" % archetype
	var tex0: Texture2D = load(p0) if ResourceLoader.exists(p0) else null
	var tex1: Texture2D = load(p1) if ResourceLoader.exists(p1) else tex0
	for aname: String in anim_specs.keys():
		var meta: Dictionary = anim_specs[aname]
		sf.add_animation(aname)
		sf.set_animation_speed(aname, float(meta["fps"]))
		sf.set_animation_loop(aname, bool(meta["loop"]))
		if aname in ["melee_strike", "dash_lunge", "special_cast"]:
			if tex1 != null: sf.add_frame(aname, tex1)
			if tex0 != null: sf.add_frame(aname, tex0)
		else:
			if tex0 != null: sf.add_frame(aname, tex0)
			if tex1 != null: sf.add_frame(aname, tex1)

	anim_sprite.sprite_frames = sf
	_play_enemy_anim("idle")

	hp_bar.max_value = max_health
	hp_bar.value = health
	hp_bar.visible = false


func _play_enemy_anim(anim_name: String) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	var target := anim_name if anim_sprite.sprite_frames.has_animation(anim_name) else "attack"
	if anim_sprite.animation != target:
		anim_sprite.play(target)
	executed_anims[target] = int(executed_anims.get(target, 0)) + 1


func on_sound_alert(sound_pos: Vector2, hear_radius: float) -> void:
	if not _dead:
		ai_controller.receive_sound_stimulus(sound_pos, hear_radius, global_position)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _stun_timer > 0.0:
		_stun_timer -= delta
		velocity = Vector2(_knockback_vx * 0.4, velocity.y + 980.0 * delta if archetype != "wraith" else 0.0)
		anim_sprite.modulate = Color(0.55, 0.75, 1.0)
		move_and_slide()
		return

	_knockback_vx = move_toward(_knockback_vx, 0.0, 900.0 * delta)
	if _chill_timer > 0.0:
		_chill_timer -= delta
	if _counter_timer > 0.0:
		_counter_timer = maxf(0.0, _counter_timer - delta)
	if _burn_timer > 0.0:
		_burn_timer -= delta
		_burn_tick += delta
		if _burn_tick >= 0.7:
			_burn_tick = 0.0
			take_damage(4, 0.0, false, 0.0)

	var spd_mult := (0.55 if _chill_timer > 0.0 else 1.0) * ai_controller.get_biome_speed_multiplier()
	if _attack_anim_timer > 0.0:
		_attack_anim_timer -= delta
		if _attack_anim_timer <= 0.0:
			anim_sprite.scale = Vector2(0.54, 0.54)
			anim_sprite.rotation = 0.0
			_play_enemy_anim("idle")

	var player := get_tree().get_first_node_in_group("player") as Node2D
	ai_controller.update_perception(self, _dir, player, delta)
	var dist_to_player := global_position.distance_to(player.global_position) if player != null else 9999.0

	# Process active multi-step queued attack sub-steps
	_process_step_queue(delta, player)

	# Telegraph countdown prior to executing procedural attack
	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		anim_sprite.modulate = _pending_spec.tint if _pending_spec != null else Color(1.0, 0.75, 0.25)
		velocity.x = _knockback_vx * 0.3
		if archetype != "wraith" and archetype != "turret":
			velocity.y += 980.0 * delta
		else:
			velocity.y = 0.0
		if _telegraph_timer <= 0.0:
			_begin_procedural_attack(player)
		move_and_slide()
		return

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity.x = _dir * move_speed * 2.25 * spd_mult + _knockback_vx
		velocity.y = 0.0 if archetype == "wraith" else (velocity.y + 980.0 * delta)
	elif archetype == "turret":
		velocity = Vector2(_knockback_vx * 0.15, 0.0)
		if (ai_controller.has_los or ai_controller.memory_timer > 0.0) and player != null:
			_dir = signf(ai_controller.last_known_player_pos.x - global_position.x)
			if _dir == 0.0:
				_dir = 1.0
			anim_sprite.flip_h = _dir < 0.0
		_tick_procedural_attack(delta, player, dist_to_player, 1.75)
	elif archetype == "wraith":
		_hover_phase += delta * 2.8
		var target_vx := _dir * move_speed * 0.95 * spd_mult
		if ai_controller.state in [EnemyAIController.AIState.PURSUE, EnemyAIController.AIState.FLANK, EnemyAIController.AIState.INVESTIGATE]:
			var aim_x := ai_controller.last_known_player_pos.x + (ai_controller.flank_side * 120.0 if ai_controller.state == EnemyAIController.AIState.FLANK else 0.0)
			target_vx = signf(aim_x - global_position.x) * move_speed * 1.18 * spd_mult
			_dir = signf(target_vx) if absf(target_vx) > 2.0 else _dir
		else:
			_check_patrol_bounds()
		velocity.x = target_vx + _knockback_vx
		velocity.y = cos(_hover_phase) * 58.0
		_tick_procedural_attack(delta, player, dist_to_player, 1.95)
	elif archetype == "sentinel":
		_shield_cycle += delta
		_shield_active = fmod(_shield_cycle, 4.5) > 2.6 or ai_controller.state == EnemyAIController.AIState.DEFEND or _counter_timer > 0.0
		anim_sprite.modulate = Color(0.68, 0.85, 1.0) if _shield_active else (Color(0.55, 0.86, 1.0) if _chill_timer > 0.0 else Color.WHITE)
		var move_fac := 0.45 if ai_controller.state == EnemyAIController.AIState.DEFEND else 0.82
		if ai_controller.state in [EnemyAIController.AIState.PURSUE, EnemyAIController.AIState.INVESTIGATE]:
			_dir = signf(ai_controller.last_known_player_pos.x - global_position.x)
			if _dir == 0.0:
				_dir = 1.0
		else:
			_check_patrol_bounds()
		velocity.x = _dir * move_speed * move_fac * spd_mult + _knockback_vx
		velocity.y += 980.0 * delta
		_tick_procedural_attack(delta, player, dist_to_player, 1.55)
	else:
		var desired_vx := _dir * move_speed * spd_mult
		if ai_controller.state == EnemyAIController.AIState.RETREAT and ai_controller.state_timer > 0.0:
			desired_vx = -_dir * move_speed * 1.15 * spd_mult
		elif ai_controller.state in [EnemyAIController.AIState.PURSUE, EnemyAIController.AIState.FLANK, EnemyAIController.AIState.INVESTIGATE]:
			var offset_x := ai_controller.flank_side * 72.0 if ai_controller.state == EnemyAIController.AIState.FLANK else 0.0
			var dx := (ai_controller.last_known_player_pos.x + offset_x) - global_position.x
			if absf(dx) > 16.0:
				_dir = signf(dx)
			desired_vx = _dir * move_speed * 1.32 * spd_mult
		else:
			_check_patrol_bounds()
			desired_vx = _dir * move_speed * spd_mult
		velocity.x = desired_vx + _knockback_vx
		velocity.y += 980.0 * delta
		anim_sprite.modulate = Color(0.55, 0.86, 1.0) if _chill_timer > 0.0 else Color.WHITE
		if biome == "forest" and ai_controller.state == EnemyAIController.AIState.PATROL:
			anim_sprite.modulate.a = 0.72
		else:
			anim_sprite.modulate.a = 1.0
		_tick_procedural_attack(delta, player, dist_to_player, 2.0)

	if archetype != "turret":
		anim_sprite.flip_h = _dir < 0.0
	if _attack_anim_timer <= 0.0 and absf(velocity.x) > 12.0 and archetype != "turret":
		_play_enemy_anim("move")
	move_and_slide()

	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider != null and collider.is_in_group("player") and collider.has_method("take_damage"):
			collider.take_damage(contact_damage)


func _tick_procedural_attack(delta: float, player: Node2D, dist_to_player: float, base_cd: float) -> void:
	if player == null or (not ai_controller.has_los and ai_controller.memory_timer <= 0.0):
		return
	if not _step_queue.is_empty():
		return
	_shoot_timer -= delta
	if _shoot_timer <= 0.0 and dist_to_player <= 680.0:
		var spec := ai_controller.pick_next_attack(self, player, _dir)
		_pending_spec = spec
		_telegraph_timer = spec.telegraph
		_shoot_timer = maxf(0.75, base_cd / spec.speed_mult + spec.recovery)
		_play_enemy_anim("telegraph")
		_spawn_telegraph_indicator(spec, player)
		ai_controller.alert_nearby_allies(self)


func _spawn_telegraph_indicator(spec: ProceduralAttackEngine.AttackSpec, player: Node2D) -> void:
	if get_parent() == null or spec == null:
		return
	var aim_dir := Vector2(_dir, 0.0)
	if player != null:
		aim_dir = (player.global_position - global_position).normalized()
	var tk := "aim_line"
	var rad := spec.range_px * 0.55
	if spec.executor_kind == "melee_counter":
		tk = "counter"
		rad = 70.0
	elif spec.is_melee or spec.executor_kind in ["melee_spin", "melee_sweep", "melee_slam", "melee_uppercut"]:
		tk = "melee_arc"
		rad = spec.range_px
	elif spec.spawns_hazard or spec.executor_kind in ["ranged_circular", "ranged_zone", "special_explosion", "special_trap"]:
		tk = "ring"
		rad = 68.0 * spec.hit_area_mult
	TelegraphFXScript.spawn(get_parent(), global_position + Vector2(0.0, spec.height_offset * 0.4), tk, spec.tint, aim_dir, rad, spec.telegraph)


func _begin_procedural_attack(player: Node2D) -> void:
	anim_sprite.modulate = Color.WHITE
	if _pending_spec == null or player == null:
		return
	var spec := _pending_spec
	_pending_spec = null
	_active_spec = spec

	executed_attack_count += 1
	executed_signatures[spec.semantic_signature] = int(executed_signatures.get(spec.semantic_signature, 0)) + 1
	executed_executors[spec.executor_kind] = int(executed_executors.get(spec.executor_kind, 0)) + 1
	attack_executed.emit(spec)

	var total_steps := maxi(1, spec.hit_count)
	if spec.executor_kind in ["ranged_circular", "ranged_zone", "special_explosion", "special_trap", "special_env"] and not spec.pattern in ["double_tap", "three_step_seq", "timed_pulse", "chain_echo"]:
		total_steps = 1

	_step_queue.clear()
	for s_i in range(total_steps):
		_step_queue.append({
			"delay": 0.0 if s_i == 0 else spec.step_interval,
			"step_idx": s_i,
			"total_steps": total_steps,
			"spec": spec,
		})
	_pending_followup_spec = spec
	_process_step_queue(0.0, player)


func _process_step_queue(delta: float, player: Node2D) -> void:
	if _step_queue.is_empty():
		if _pending_followup_spec != null and player != null:
			var fspec := _pending_followup_spec
			_pending_followup_spec = null
			_execute_followup(fspec, player)
		return

	_step_queue[0]["delay"] = float(_step_queue[0]["delay"]) - delta
	while not _step_queue.is_empty() and float(_step_queue[0]["delay"]) <= 0.0:
		var item: Dictionary = _step_queue.pop_front()
		if player != null:
			_execute_single_step(item["spec"] as ProceduralAttackEngine.AttackSpec, int(item["step_idx"]), int(item["total_steps"]), player)


func _execute_single_step(spec: ProceduralAttackEngine.AttackSpec, step_idx: int, total_steps: int, player: Node2D) -> void:
	_dir = signf(player.global_position.x - global_position.x)
	if _dir == 0.0:
		_dir = 1.0
	anim_sprite.flip_h = _dir < 0.0

	_attack_anim_timer = 0.32
	_play_enemy_anim(spec.required_anim)
	_apply_attack_pose_visuals(spec, step_idx)

	var dmg := maxi(4, int(round(float(contact_damage) * spec.damage_mult / (1.35 if total_steps >= 3 else 1.0))))
	var strike_pos := global_position + Vector2(_dir * 26.0, spec.height_offset * 0.5)

	match spec.executor_kind:
		"melee_single", "melee_charged", "melee_multi", "melee_sweep", "melee_uppercut":
			if step_idx > 0:
				velocity.x += _dir * 165.0
			var fx_pat := "MELEE_SLAM" if spec.executor_kind == "melee_charged" else "MELEE_ARC"
			MeleeSlashFX.spawn(get_parent(), strike_pos, _dir > 0.0, spec.range_px * 0.72, spec.tint, fx_pat)
			_apply_melee_hitbox(spec, player, dmg, false)
			if spec.executor_kind == "melee_uppercut" and global_position.distance_to(player.global_position) <= spec.range_px and player.has_method("apply_external_impulse"):
				player.apply_external_impulse(Vector2(_dir * 95.0, -330.0))
			elif spec.executor_kind == "melee_sweep" and global_position.distance_to(player.global_position) <= spec.range_px and player.has_method("apply_external_impulse"):
				player.apply_external_impulse(Vector2(_dir * 240.0, -80.0))
		"melee_spin":
			MeleeSlashFX.spawn(get_parent(), global_position, _dir > 0.0, spec.range_px * 0.85, spec.tint, "MAGIC_NOVA")
			_apply_melee_hitbox(spec, player, dmg, true)
		"melee_slam", "melee_slam_jump":
			if spec.executor_kind == "melee_slam_jump" and step_idx == 0 and archetype != "turret":
				if is_on_floor():
					velocity.y = -360.0
				_dash_timer = 0.28
			MeleeSlashFX.spawn(get_parent(), strike_pos + Vector2(0, 14), _dir > 0.0, spec.range_px * 0.9, spec.tint, "MELEE_SLAM")
			_apply_melee_hitbox(spec, player, dmg, true)
			HazardZoneFXScript.spawn(get_parent(), global_position + Vector2(_dir * 38.0, 16.0), spec.tint, 56.0 * spec.hit_area_mult, maxi(4, dmg / 2), spec.status_effect, 0.30, 1.0)
		"melee_grab":
			TelegraphFXScript.spawn(get_parent(), global_position, "beam", spec.tint, (player.global_position - global_position).normalized(), spec.range_px, 0.24)
			if global_position.distance_to(player.global_position) <= spec.range_px:
				var pull_dir := (global_position - player.global_position).normalized()
				if player.has_method("apply_external_impulse"):
					player.apply_external_impulse(pull_dir * 380.0 + Vector2(0, -110.0))
				if player.has_method("take_damage"):
					player.take_damage(dmg)
				if player.has_method("apply_status_effect"):
					player.apply_status_effect("chill")
		"melee_counter":
			_counter_timer = 0.85
			FloatingText.spawn(get_parent(), global_position - Vector2(0, 22), "CONTRAATAQUE", spec.tint, false)
			TelegraphFXScript.spawn(get_parent(), global_position, "counter", spec.tint, Vector2(_dir, 0), 74.0, 0.85)
		"ranged_circular":
			var ring_cnt := maxi(6, spec.spread_count * 2)
			var spd := (315.0 if archetype == "wraith" else 345.0) * spec.speed_mult
			for idx in range(ring_cnt):
				var ang := TAU * float(idx) / float(ring_cnt) + float(step_idx) * 0.25
				var v := Vector2(cos(ang), sin(ang)) * spd
				_emit_proj(global_position + v.normalized() * 24.0, v, dmg, spec)
		"ranged_zone":
			var zpos := player.global_position + Vector2(rng_jitter(spec, step_idx), 12.0)
			if "quake" in spec.family:
				zpos = global_position + Vector2(0, 14.0)
			HazardZoneFXScript.spawn(get_parent(), zpos, spec.tint, 58.0 * spec.hit_area_mult, dmg, spec.status_effect, 0.44, 1.6)
		"move_dash":
			_dash_timer = 0.30
			MeleeSlashFX.spawn(get_parent(), strike_pos, _dir > 0.0, 82.0 * spec.hit_area_mult, spec.tint, "MELEE_ARC")
			_apply_melee_hitbox(spec, player, dmg, false)
		"move_pounce":
			if archetype != "turret":
				velocity.y = -390.0 if archetype != "wraith" else -160.0
				_dash_timer = 0.34
			MeleeSlashFX.spawn(get_parent(), strike_pos, _dir > 0.0, 92.0 * spec.hit_area_mult, spec.tint, "MELEE_SLAM")
			_apply_melee_hitbox(spec, player, dmg, false)
		"move_high_drop":
			if archetype != "turret":
				velocity.y = 460.0
				_dash_timer = 0.24
			HazardZoneFXScript.spawn(get_parent(), global_position + Vector2(_dir * 20.0, 20.0), spec.tint, 62.0 * spec.hit_area_mult, dmg, spec.status_effect, 0.28, 1.1)
		"move_strafe":
			var strafe_dir := -_dir if (step_idx % 2 == 1) else _dir
			if archetype != "turret":
				velocity.x = strafe_dir * move_speed * 1.85
			_fire_aimed_spread(player, dmg, spec, step_idx)
		"move_backstab":
			var target_x := player.global_position.x + _dir * 68.0
			var space := get_world_2d().direct_space_state if is_inside_tree() else null
			var clear := true
			if space != null:
				var q := PhysicsPointQueryParameters2D.new()
				q.position = Vector2(target_x, player.global_position.y)
				q.collision_mask = 1
				clear = space.intersect_point(q, 1).is_empty()
			if clear and archetype != "turret":
				global_position.x = clampf(target_x, patrol_min_x, patrol_max_x)
				_dir = signf(player.global_position.x - global_position.x)
				if _dir == 0.0: _dir = 1.0
				anim_sprite.flip_h = _dir < 0.0
			MeleeSlashFX.spawn(get_parent(), global_position + Vector2(_dir * 22, 0), _dir > 0.0, 96.0 * spec.hit_area_mult, spec.tint, "MELEE_ARC")
			_apply_melee_hitbox(spec, player, dmg, false)
		"move_retreat":
			if archetype != "turret":
				velocity.x = -_dir * move_speed * 2.1
				if is_on_floor():
					velocity.y = -240.0
			_fire_aimed_spread(player, dmg, spec, step_idx)
		"special_explosion":
			var exp_pos := player.global_position if archetype == "turret" else global_position.lerp(player.global_position, 0.72)
			HazardZoneFXScript.spawn(get_parent(), exp_pos, spec.tint, 72.0 * spec.hit_area_mult, dmg, spec.status_effect, 0.42, 1.5)
			_fire_aimed_spread(player, maxi(4, dmg / 2), spec, step_idx)
		"special_wave":
			var wave_dir := Vector2(_dir, 0.0)
			var wspd := 410.0 * spec.speed_mult
			_emit_proj(global_position + Vector2(_dir * 26.0, 10.0), wave_dir * wspd, dmg, spec)
			HazardZoneFXScript.spawn(get_parent(), global_position + Vector2(_dir * 72.0, 18.0), spec.tint, 50.0 * spec.hit_area_mult, maxi(4, dmg / 2), spec.status_effect, 0.34, 1.2)
		"special_summon":
			if step_idx == 0:
				var wcount := clampi(spec.spread_count, 2, 3)
				for wi in range(wcount):
					var off := Vector2((float(wi) - 0.5 * float(wcount - 1)) * 46.0, -48.0 - float(wi % 2) * 18.0)
					var wisp: Node2D = SummonedWispFXScript.spawn(get_parent(), global_position + off, spec.tint, maxi(4, dmg / 2), spec.status_effect, spec.trajectory, 330.0 * spec.speed_mult, 2, float(wi) * 1.4)
					if wisp != null:
						wisp.fire_requested.connect(_on_wisp_fire)
		"special_trap":
			var tpos := player.global_position + Vector2(rng_jitter(spec, step_idx) * 0.5, 16.0)
			HazardZoneFXScript.spawn(get_parent(), tpos, spec.tint, 48.0 * spec.hit_area_mult, dmg, spec.status_effect, 0.45, 4.0)
		"special_env":
			var epos := player.global_position
			TelegraphFXScript.spawn(get_parent(), epos + Vector2(0, -160), "beam", spec.tint, Vector2.DOWN, 180.0, 0.40)
			HazardZoneFXScript.spawn(get_parent(), epos, spec.tint, 68.0 * spec.hit_area_mult, dmg, spec.status_effect, 0.45, 1.8)
		"special_chain", "special_combined":
			if step_idx == 0:
				_dash_timer = 0.24
				MeleeSlashFX.spawn(get_parent(), strike_pos, _dir > 0.0, 88.0 * spec.hit_area_mult, spec.tint, "MELEE_ARC")
				_apply_melee_hitbox(spec, player, dmg, false)
			elif step_idx == 1:
				_fire_aimed_spread(player, dmg, spec, step_idx)
			else:
				HazardZoneFXScript.spawn(get_parent(), player.global_position, spec.tint, 56.0 * spec.hit_area_mult, dmg, spec.status_effect, 0.36, 1.4)
		_:
			# ranged_direct, ranged_burst, ranged_fan
			_fire_aimed_spread(player, dmg, spec, step_idx)


func _apply_attack_pose_visuals(spec: ProceduralAttackEngine.AttackSpec, step_idx: int) -> void:
	if anim_sprite == null:
		return
	var dir_sign := 1.0 if _dir >= 0.0 else -1.0
	if spec.is_melee:
		anim_sprite.scale = Vector2(0.64, 0.48) if (step_idx % 2 == 0) else Vector2(0.50, 0.64)
		anim_sprite.rotation = dir_sign * (0.16 if step_idx % 2 == 0 else -0.14)
	elif spec.is_dash:
		anim_sprite.scale = Vector2(0.68, 0.46)
		anim_sprite.rotation = dir_sign * 0.22
	elif spec.category == "SPECIAL":
		anim_sprite.scale = Vector2(0.62, 0.62)
		anim_sprite.rotation = 0.0
	else:
		anim_sprite.scale = Vector2(0.58, 0.52)
		anim_sprite.rotation = -dir_sign * 0.08


func _apply_melee_hitbox(spec: ProceduralAttackEngine.AttackSpec, player: Node2D, dmg: int, hit_all_around: bool) -> void:
	if player == null or not player.has_method("take_damage"):
		return
	var delta_v := player.global_position - (global_position + Vector2(0.0, spec.height_offset * 0.35))
	var in_front := hit_all_around or ((delta_v.x * _dir) >= -18.0)
	var vert_tol := 70.0 * spec.hit_area_mult
	if in_front and absf(delta_v.x) <= spec.range_px and absf(delta_v.y) <= vert_tol:
		player.take_damage(dmg)
		if not spec.status_effect.is_empty():
			if spec.status_effect == "siphon":
				heal(maxi(3, dmg / 2))
			elif player.has_method("apply_status_effect"):
				player.apply_status_effect(spec.status_effect)


func _fire_aimed_spread(player: Node2D, dmg: int, spec: ProceduralAttackEngine.AttackSpec, step_idx: int) -> void:
	var aim_pos := player.global_position
	if spec.aim_mode == "lead_predict" and "velocity" in player:
		aim_pos += player.velocity * 0.26
	elif spec.aim_mode == "offset_high":
		aim_pos += Vector2(0, -36.0)
	elif spec.aim_mode == "offset_low":
		aim_pos += Vector2(0, 22.0)

	var base_dir := (aim_pos - global_position).normalized()
	if base_dir == Vector2.ZERO:
		base_dir = Vector2(_dir, 0.0)
	if spec.pattern in ["alternating_fan", "alternating_side"]:
		base_dir = base_dir.rotated(0.14 if (step_idx % 2 == 0) else -0.14)

	var base_spd := (310.0 if archetype == "wraith" else 350.0) * spec.speed_mult
	var cnt := maxi(1, spec.spread_count)
	var arc := (0.24 if cnt <= 3 else 0.18) * spec.hit_area_mult
	for idx in range(cnt):
		var offset_i := float(idx) - float(cnt - 1) * 0.5
		var v := base_dir.rotated(offset_i * arc) * base_spd
		_emit_proj(global_position + v.normalized() * 26.0, v, dmg, spec)


func _execute_followup(spec: ProceduralAttackEngine.AttackSpec, player: Node2D) -> void:
	if _dead or spec == null or player == null:
		return
	match spec.followup:
		"retreat_hop", "backstep_shot":
			if archetype != "turret":
				velocity.x = -_dir * move_speed * 1.65
			if spec.followup == "backstep_shot":
				var d := (player.global_position - global_position).normalized()
				_emit_proj(global_position + d * 24.0, d * 320.0 * spec.speed_mult, maxi(4, int(contact_damage * 0.6)), spec)
		"side_flank", "orbit_drift":
			ai_controller.flank_side *= -1.0
		"second_dash", "advancing_step", "pressure_step":
			if archetype != "turret":
				velocity.x += _dir * move_speed * 1.4
		"raise_guard", "bastion_brace":
			if archetype == "sentinel":
				_shield_active = true
				_shield_cycle = 3.0
		"ground_quake", "pulse_nova", "burst_echo", "pulse_echo":
			if spec.followup == "ground_quake":
				HazardZoneFXScript.spawn(get_parent(), global_position + Vector2(0, 16), spec.tint, 52.0, maxi(4, contact_damage / 2), spec.status_effect, 0.35, 1.0)
			else:
				var d2 := (player.global_position - global_position).normalized()
				_emit_proj(global_position + d2 * 24.0, d2 * 300.0 * spec.speed_mult, maxi(4, int(contact_damage * 0.55)), spec)
		"phase_vanish", "blink_behind":
			if archetype == "wraith":
				global_position.x = clampf(global_position.x - _dir * 64.0, patrol_min_x, patrol_max_x)


func rng_jitter(spec: ProceduralAttackEngine.AttackSpec, step_idx: int) -> float:
	return float(((spec.hash_id + step_idx * 17) % 60) - 30)


func _on_wisp_fire(pos: Vector2, vel: Vector2, dmg: int, tint: Color, status_eff: String, traj: String) -> void:
	if _dead:
		return
	if shoot_procedural_requested.get_connections().size() > 0:
		shoot_procedural_requested.emit(pos, vel, dmg, tint, status_eff, traj, 0, 0.0, 0.9)
	else:
		shoot_requested.emit(pos, vel, dmg)


func _emit_proj(pos: Vector2, vel: Vector2, dmg: int, spec: ProceduralAttackEngine.AttackSpec) -> void:
	if shoot_procedural_requested.get_connections().size() > 0:
		shoot_procedural_requested.emit(pos, vel, dmg, spec.tint, spec.status_effect, spec.trajectory, spec.bounces, spec.homing, spec.hit_area_mult)
	else:
		shoot_requested.emit(pos, vel, dmg)


func _check_patrol_bounds() -> void:
	if global_position.x >= patrol_max_x:
		_dir = -1.0
	elif global_position.x <= patrol_min_x:
		_dir = 1.0


func heal(amount: int) -> void:
	if _dead:
		return
	health = mini(max_health, health + amount)
	hp_bar.value = health


func break_shield() -> void:
	if _shield_active:
		_shield_active = false
		_shield_cycle = 0.0
		FloatingText.spawn(get_parent(), global_position - Vector2(0, 18), "¡ESCUDO ROTO!", Color(0.98, 0.72, 0.28), true)


func apply_status_effect(effect: String) -> void:
	match effect:
		"chill":
			_chill_timer = 2.8
		"shock":
			_stun_timer = maxf(_stun_timer, 0.75)
		"burn":
			_burn_timer = 2.8
		"armor_break":
			break_shield()


func take_damage(amount: int, stun: float = 0.0, is_crit: bool = false, knockback_vx: float = 0.0) -> void:
	if _dead:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node2D

	# Counter stance riposte!
	if _counter_timer > 0.0 and pl != null:
		_counter_timer = 0.0
		var riposte_dmg := maxi(6, int(round(float(contact_damage) * 1.25)))
		FloatingText.spawn(get_parent(), global_position - Vector2(0, 26), "¡RIPOSTA!", Color(1.0, 0.85, 0.25), true)
		MeleeSlashFX.spawn(get_parent(), global_position + Vector2(_dir * 26.0, 0.0), _dir > 0.0, 108.0, Color(1.0, 0.85, 0.25), "MELEE_SLAM")
		if global_position.distance_to(pl.global_position) <= 135.0 and pl.has_method("take_damage"):
			pl.take_damage(riposte_dmg)
		elif shoot_requested.get_connections().size() > 0:
			var rdir := (pl.global_position - global_position).normalized()
			shoot_requested.emit(global_position + rdir * 24.0, rdir * 420.0, riposte_dmg)

	var final_amt := amount
	if _shield_active and archetype == "sentinel":
		final_amt = maxi(2, int(round(amount * 0.5)))
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -16), "ESCUDO", Color(0.65, 0.85, 1.0), false)
	health = maxi(0, health - final_amt)
	hp_bar.visible = true
	hp_bar.value = health
	_knockback_vx = knockback_vx * (0.4 if archetype == "turret" else 1.0)
	if stun > 0.0:
		_stun_timer = maxf(_stun_timer, stun)

	if pl != null:
		ai_controller.receive_sound_stimulus(pl.global_position, 520.0, global_position)
		ai_controller.alert_nearby_allies(self)
		if archetype == "scout" and health < max_health / 2:
			ai_controller.state = EnemyAIController.AIState.RETREAT
			ai_controller.state_timer = 0.45
		elif archetype == "wraith" and biome == "graveyard" and ai_controller.rng.randf() < 0.35:
			global_position.x += ai_controller.flank_side * 48.0

	anim_sprite.modulate = Color(1.0, 0.35, 0.35) if not is_crit else Color(1.0, 0.85, 0.25)
	var tw := create_tween()
	tw.tween_property(anim_sprite, "modulate", Color.WHITE, 0.14)
	if health <= 0:
		_dead = true
		enemy_died.emit(self)
		queue_free()
