extends CharacterBody2D

## Unique per-world Boss entity powered by BossCombatProfiles (exclusive attack families,
## 3-4 distinct combat phases, observable player adaptation, real phase-locked moves & arena
## mechanics, and >= 10,000,000 legal combinations per boss).

const TelegraphFXScript := preload("res://scripts/combat/telegraph_fx.gd")
const HazardZoneFXScript := preload("res://scripts/combat/hazard_zone_fx.gd")
const SummonedWispFXScript := preload("res://scripts/combat/summoned_wisp_fx.gd")

signal health_changed(current: int, maximum: int, phase_name: String, attack_name: String)
signal phase_transition_started(boss_data: DataModels.BossData, new_phase: int, phase_title: String)
signal boss_attack_executed(executor_kind: String)
signal defeated(boss_data: DataModels.BossData)
signal shoot_requested(pos: Vector2, vel: Vector2, damage: int)
signal shoot_procedural_requested(pos: Vector2, vel: Vector2, damage: int, tint: Color, status_effect: String, traj: String, bounces: int, homing: float, area_mult: float)

var boss_data: DataModels.BossData = null
var current_health: int = 500
var max_health: int = 500
var _phase: int = 1
var _max_phases: int = 3
var _dir: float = 1.0
var _patrol_min_x: float = 140.0
var _patrol_max_x: float = 1140.0
var _attack_timer: float = 1.15
var _telegraph_timer: float = 0.0
var _dash_timer: float = 0.0
var _hover_t: float = 0.0
var _cinematic_pause: bool = false
var _dead: bool = false

var _profile: Dictionary = {}
var _adaptation := BossCombatProfiles.AdaptationTracker.new()
var _rng := RandomNumberGenerator.new()
var _recent_hashes: Array[int] = []
var _pending_spec: ProceduralAttackEngine.AttackSpec = null
var _step_queue: Array[Dictionary] = []
var _pending_arena_spec: ProceduralAttackEngine.AttackSpec = null
var _last_attack_label: String = ""

# Live QA audit counters
var executed_attack_count: int = 0
var executed_families: Dictionary = {}
var executed_executors: Dictionary = {}

@onready var sprite: Sprite2D = $Sprite2D
@onready var aura: Sprite2D = $Aura


func setup(data: DataModels.BossData, pos: Vector2, min_x: float, max_x: float) -> void:
	boss_data = data
	max_health = data.max_health
	current_health = data.max_health
	global_position = pos
	_patrol_min_x = min_x
	_patrol_max_x = max_x
	_profile = BossCombatProfiles.get_profile(data.id)
	_max_phases = int(_profile.get("max_phases", 3))
	_rng.seed = hash(data.id) & 0x7FFFFFFF
	if is_inside_tree():
		_init_boss()
	else:
		ready.connect(_init_boss, CONNECT_ONE_SHOT)


func _init_boss() -> void:
	add_to_group("bosses")
	collision_layer = 4
	collision_mask = 1 | 2
	if boss_data != null:
		if boss_data.id == "boss_10" and ResourceLoader.exists("res://assets/images/characters/villain/vane_idle_0.png"):
			sprite.texture = load("res://assets/images/characters/villain/vane_idle_0.png")
		elif ResourceLoader.exists(boss_data.sprite):
			sprite.texture = load(boss_data.sprite)
	sprite.scale = Vector2(0.45, 0.45)
	var intro_tw := create_tween()
	intro_tw.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_emit_hud_update()


func set_cinematic_hold(hold: bool) -> void:
	_cinematic_pause = hold
	if hold:
		velocity = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if _dead or boss_data == null or _cinematic_pause:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	_adaptation.observe(player, global_position, delta)
	_hover_t += delta * (2.2 + float(_phase) * 0.65)

	var mv_style := str(_profile.get("movement_style", "hover"))
	var base_speed := 125.0 + float(_phase * 42)
	if mv_style in ["locomotive_charge", "tidal_surge", "glacial_skate"]:
		base_speed *= 1.18
	elif mv_style in ["armored_stomp", "solemn_advance"]:
		base_speed *= 0.85

	_process_step_queue(delta, player)

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		sprite.modulate = _pending_spec.tint if _pending_spec != null else Color(1.0, 0.82, 0.3)
		velocity.x *= 0.6
		velocity.y = 0.0
		if _telegraph_timer <= 0.0:
			_begin_phase_attack(player)
		move_and_slide()
		return

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity.x = _dir * base_speed * 2.55
	else:
		velocity.x = _dir * base_speed
	velocity.y = sin(_hover_t * 1.4) * 72.0 if mv_style == "canopy_leap" else cos(_hover_t) * 52.0

	if global_position.x >= _patrol_max_x:
		_dir = -1.0
	elif global_position.x <= _patrol_min_x:
		_dir = 1.0
	sprite.flip_h = _dir < 0.0

	move_and_slide()

	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider != null and collider.is_in_group("player") and collider.has_method("take_damage"):
			var dmg := 24 + (_phase * 4)
			if ProgressionManager.has_skill("sup_4"):
				dmg = int(round(dmg * 0.75))
			collider.take_damage(dmg)

	_attack_timer -= delta
	if _attack_timer <= 0.0 and _step_queue.is_empty() and player != null:
		var dist := global_position.distance_to(player.global_position)
		_pending_spec = BossCombatProfiles.generate_boss_attack(
			boss_data.id, _phase, dist, _adaptation, _rng, _recent_hashes, get_world_2d().direct_space_state, global_position
		)
		_telegraph_timer = _pending_spec.telegraph
		_last_attack_label = _pending_spec.family.replace("_", " ").capitalize()
		_spawn_boss_telegraph(_pending_spec, player)
		_emit_hud_update()


func _spawn_boss_telegraph(spec: ProceduralAttackEngine.AttackSpec, player: Node2D) -> void:
	if get_parent() == null or spec == null:
		return
	var aim_dir := (player.global_position - global_position).normalized() if player != null else Vector2(_dir, 0)
	var tk := "aim_line"
	var rad := 220.0
	if spec.executor_kind == "boss_beam":
		tk = "beam"
		rad = 520.0
	elif spec.executor_kind in ["boss_slam", "boss_combo"]:
		tk = "melee_arc"
		rad = 185.0
	elif spec.executor_kind in ["boss_ring", "boss_zone", "boss_vortex"]:
		tk = "ring"
		rad = 120.0
	TelegraphFXScript.spawn(get_parent(), global_position, tk, spec.tint, aim_dir, rad, spec.telegraph)


func _begin_phase_attack(player: Node2D) -> void:
	sprite.modulate = Color.WHITE
	if player == null or _pending_spec == null:
		_attack_timer = 1.0
		return
	var spec := _pending_spec
	_pending_spec = null

	executed_attack_count += 1
	executed_families[spec.family] = int(executed_families.get(spec.family, 0)) + 1
	executed_executors[spec.executor_kind] = int(executed_executors.get(spec.executor_kind, 0)) + 1

	var steps := maxi(1, spec.hit_count)
	_step_queue.clear()
	for si in range(steps):
		_step_queue.append({
			"delay": 0.0 if si == 0 else spec.step_interval,
			"step_idx": si,
			"total_steps": steps,
			"spec": spec,
		})
	_pending_arena_spec = spec
	_process_step_queue(0.0, player)
	_attack_timer = maxf(0.55, (1.28 - float(_phase) * 0.14) + spec.recovery * 0.4)


func _process_step_queue(delta: float, player: Node2D) -> void:
	if _step_queue.is_empty():
		if _pending_arena_spec != null and player != null:
			var aspec := _pending_arena_spec
			_pending_arena_spec = null
			_trigger_arena_mechanic(aspec, player)
		return
	_step_queue[0]["delay"] = float(_step_queue[0]["delay"]) - delta
	while not _step_queue.is_empty() and float(_step_queue[0]["delay"]) <= 0.0:
		var item: Dictionary = _step_queue.pop_front()
		if player != null:
			_execute_boss_step(item["spec"] as ProceduralAttackEngine.AttackSpec, int(item["step_idx"]), player)


func _execute_boss_step(spec: ProceduralAttackEngine.AttackSpec, step_idx: int, player: Node2D) -> void:
	var dmg := int(round(float(16 + (_phase * 4)) * spec.damage_mult))
	if ProgressionManager.has_skill("sup_4"):
		dmg = int(round(dmg * 0.75))

	var aim_pos := player.global_position
	if spec.aim_mode == "lead_predict" and "velocity" in player:
		aim_pos += player.velocity * 0.30
	elif spec.aim_mode == "offset_high":
		aim_pos += Vector2(0, -40.0)
	elif spec.aim_mode == "offset_low":
		aim_pos += Vector2(0, 24.0)

	var to_player := (aim_pos - global_position).normalized()
	if to_player == Vector2.ZERO:
		to_player = Vector2(-1, 0)
	_dir = signf(player.global_position.x - global_position.x)
	if _dir == 0.0: _dir = 1.0
	if step_idx == 0:
		boss_attack_executed.emit(spec.executor_kind)

	match spec.executor_kind:
		"boss_slam":
			_dash_timer = 0.25
			MeleeSlashFX.spawn(get_parent(), global_position + Vector2(_dir * 52.0, 12.0), _dir > 0.0, 165.0, spec.tint, "MELEE_SLAM")
			if global_position.distance_to(player.global_position) <= 195.0 and player.has_method("take_damage"):
				player.take_damage(dmg)
				if player.has_method("apply_status_effect") and not spec.status_effect.is_empty():
					player.apply_status_effect(spec.status_effect)
			HazardZoneFXScript.spawn(get_parent(), global_position + Vector2(_dir * 86.0, 48.0), spec.tint, 82.0, maxi(6, dmg / 2), spec.status_effect, 0.34, 1.3)
		"boss_charge":
			_dash_timer = 0.52
			MeleeSlashFX.spawn(get_parent(), global_position + Vector2(_dir * 42.0, 0.0), _dir > 0.0, 130.0, spec.tint, "MELEE_ARC")
			_fire_boss_fan(to_player, maxi(2, spec.spread_count / 2), dmg, spec, step_idx)
		"boss_beam":
			TelegraphFXScript.spawn(get_parent(), global_position, "beam", spec.tint, to_player, 580.0, 0.22)
			var beam_spd := 560.0 * spec.speed_mult
			for bi in range(3):
				_emit_boss_proj(global_position + to_player * (42.0 + float(bi) * 24.0), to_player * beam_spd, dmg, spec)
		"boss_ring":
			var ring_cnt := maxi(8, spec.spread_count * 2)
			var spd := 335.0 * spec.speed_mult
			for ri in range(ring_cnt):
				var ang := TAU * float(ri) / float(ring_cnt) + float(step_idx) * 0.28
				var v := Vector2(cos(ang), sin(ang)) * spd
				_emit_boss_proj(global_position + v.normalized() * 48.0, v, dmg, spec)
		"boss_zone":
			for zi in range(maxi(1, mini(3, _phase))):
				var zx := clampf(player.global_position.x + float(zi - 1) * 135.0, _patrol_min_x, _patrol_max_x)
				HazardZoneFXScript.spawn(get_parent(), Vector2(zx, player.global_position.y + 12.0), spec.tint, 74.0, dmg, spec.status_effect, 0.44, 1.8)
		"boss_summon":
			if step_idx == 0:
				var wcnt := clampi(_phase + 1, 2, 4)
				for wi in range(wcnt):
					var off := Vector2((float(wi) - 0.5 * float(wcnt - 1)) * 74.0, -70.0)
					var wisp: Node2D = SummonedWispFXScript.spawn(get_parent(), global_position + off, spec.tint, maxi(6, dmg / 2), spec.status_effect, spec.trajectory, 340.0 * spec.speed_mult, 2, float(wi) * 1.1)
					if wisp != null:
						wisp.fire_requested.connect(_on_wisp_fire)
		"boss_vortex":
			var pull_dir := (global_position - player.global_position).normalized()
			if player.has_method("apply_external_impulse"):
				player.apply_external_impulse(pull_dir * 320.0 + Vector2(0, -90.0))
			HazardZoneFXScript.spawn(get_parent(), player.global_position, spec.tint, 86.0, maxi(6, dmg / 2), spec.status_effect, 0.42, 1.6)
			_fire_boss_fan(to_player, spec.spread_count, dmg, spec, step_idx)
		"boss_combo":
			if step_idx == 0:
				_dash_timer = 0.34
				MeleeSlashFX.spawn(get_parent(), global_position + Vector2(_dir * 52.0, 0.0), _dir > 0.0, 170.0, spec.tint, "MELEE_SLAM")
				if global_position.distance_to(player.global_position) <= 190.0 and player.has_method("take_damage"):
					player.take_damage(dmg)
			elif step_idx == 1:
				var rcnt := maxi(6, spec.spread_count)
				for ri in range(rcnt):
					var ang := TAU * float(ri) / float(rcnt)
					var v := Vector2(cos(ang), sin(ang)) * (360.0 * spec.speed_mult)
					_emit_boss_proj(global_position + v.normalized() * 48.0, v, dmg, spec)
			else:
				HazardZoneFXScript.spawn(get_parent(), player.global_position, spec.tint, 90.0, dmg, spec.status_effect, 0.38, 1.8)
		_:
			# boss_barrage
			_fire_boss_fan(to_player, spec.spread_count, dmg, spec, step_idx)

	if str(_profile.get("movement_style", "")) in ["clinic_blink", "chronos_warp", "cosmic_omnipresence"] and _phase >= 2 and _rng.randf() < 0.35:
		global_position.x = clampf(global_position.x + (-_dir * 160.0), _patrol_min_x + 40.0, _patrol_max_x - 40.0)


func _fire_boss_fan(to_player: Vector2, count: int, dmg: int, spec: ProceduralAttackEngine.AttackSpec, step_idx: int) -> void:
	var cnt := maxi(1, count)
	var fan_step := 0.22 if cnt <= 5 else 0.14
	var base_spd := 370.0 * spec.speed_mult
	var tilt := 0.12 if (step_idx % 2 == 0) else -0.12
	for idx in range(cnt):
		var offset_i := float(idx) - float(cnt - 1) * 0.5
		var v := to_player.rotated(offset_i * fan_step + (tilt if cnt > 1 else 0.0)) * base_spd
		var spawn_pos := global_position + v.normalized() * 48.0
		_emit_boss_proj(spawn_pos, v, dmg, spec)


func _trigger_arena_mechanic(spec: ProceduralAttackEngine.AttackSpec, player: Node2D) -> void:
	if _phase < 2 or _dead or spec == null or player == null:
		return
	var mech := spec.followup
	if "rain" in mech or "stalactite" in mech or "spores" in mech or "icicle" in mech or "drop" in mech or "mortar" in mech:
		var px := player.global_position.x
		TelegraphFXScript.spawn(get_parent(), Vector2(px, player.global_position.y - 180.0), "beam", spec.tint, Vector2.DOWN, 200.0, 0.42)
		HazardZoneFXScript.spawn(get_parent(), Vector2(px, player.global_position.y + 8.0), spec.tint, 68.0, 14 + _phase * 3, spec.status_effect, 0.45, 1.5)
	elif "fissure" in mech or "roots" in mech or "geyser" in mech or "vent" in mech or "pillar" in mech or "acid" in mech or "mist" in mech:
		HazardZoneFXScript.spawn(get_parent(), player.global_position + Vector2(_dir * 45.0, 14.0), spec.tint, 72.0, 14 + _phase * 3, spec.status_effect, 0.45, 1.8)
	elif "pull" in mech or "well" in mech or "rift" in mech:
		if player.has_method("apply_external_impulse"):
			var pdir := (global_position - player.global_position).normalized()
			player.apply_external_impulse(pdir * 210.0)


func _on_wisp_fire(pos: Vector2, vel: Vector2, dmg: int, tint: Color, status_eff: String, traj: String) -> void:
	if _dead:
		return
	if shoot_procedural_requested.get_connections().size() > 0:
		shoot_procedural_requested.emit(pos, vel, dmg, tint, status_eff, traj, 0, 0.0, 1.0)
	else:
		shoot_requested.emit(pos, vel, dmg)


func _emit_boss_proj(pos: Vector2, vel: Vector2, dmg: int, spec: ProceduralAttackEngine.AttackSpec) -> void:
	if shoot_procedural_requested.get_connections().size() > 0:
		shoot_procedural_requested.emit(pos, vel, dmg, spec.tint, spec.status_effect, spec.trajectory, spec.bounces, spec.homing, 1.15)
	else:
		shoot_requested.emit(pos, vel, dmg)


func apply_status_effect(effect: String) -> void:
	if _dead or boss_data == null:
		return
	var vuln := str(_profile.get("vulnerability", ""))
	if not vuln.is_empty() and (effect == vuln or vuln == "all"):
		current_health = maxi(1, current_health - 22)
		FloatingText.spawn(get_parent(), global_position - Vector2(0, 32), "¡VULNERABLE!", Color(1.0, 0.85, 0.25), true)
	if is_instance_valid(sprite):
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(0.65, 0.85, 1.0), 0.10)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.18)


func take_damage(amount: int, _stun: float = 0.0, is_crit: bool = false, _knockback_vx: float = 0.0) -> void:
	if _dead or boss_data == null:
		return
	current_health = maxi(0, current_health - amount)
	var ratio := float(current_health) / float(maxf(1, max_health))
	var new_phase := _phase
	if _max_phases >= 4:
		new_phase = 1 if ratio > 0.72 else (2 if ratio > 0.48 else (3 if ratio > 0.22 else 4))
	else:
		new_phase = 1 if ratio > 0.6 else (2 if ratio > 0.25 else 3)

	if new_phase != _phase:
		var prev_phase := _phase
		_phase = new_phase
		AudioManager.play_sfx("res://assets/audio/sound_effects/boss_phase.wav")
		aura.modulate = Color(0.96, 0.55, 0.16, 0.48) if _phase == 2 else (Color(1.0, 0.12, 0.28, 0.56) if _phase == 3 else Color(0.86, 0.25, 0.98, 0.68))
		var surge := create_tween()
		surge.tween_property(sprite, "scale", Vector2(1.22, 1.22), 0.18)
		surge.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.22)
		if boss_data.id == "boss_10":
			var phase_tex := "res://assets/images/characters/villain/vane_phase2.png" if _phase == 2 else "res://assets/images/bosses/boss_10_final.png"
			if ResourceLoader.exists(phase_tex):
				sprite.texture = load(phase_tex)
		if prev_phase < 2 and _phase >= 2:
			phase_transition_started.emit(boss_data, _phase, "SEGUNDA FASE — %s" % boss_data.title.to_upper())
	elif boss_data.id == "boss_10" and _phase == 1 and ResourceLoader.exists("res://assets/images/characters/villain/vane_hurt_0.png"):
		sprite.texture = load("res://assets/images/characters/villain/vane_hurt_0.png")

	sprite.modulate = Color(1.0, 0.4, 0.4) if not is_crit else Color(1.0, 0.9, 0.25)
	var rest_mod := Color(1.0, 1.0, 1.0, 0.22) if (_phase >= 2 and get_tree() != null and get_tree().get_first_node_in_group("combat_3d_stage") != null) else Color.WHITE
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", rest_mod, 0.14)
	if boss_data.id == "boss_10" and _phase == 1:
		tw.tween_callback(func() -> void:
			if is_instance_valid(sprite) and not _dead and _phase == 1 and ResourceLoader.exists("res://assets/images/characters/villain/vane_combat.png"):
				sprite.texture = load("res://assets/images/characters/villain/vane_combat.png")
		)

	_emit_hud_update()

	if current_health <= 0:
		_dead = true
		_spawn_death_burst()
		defeated.emit(boss_data)
		queue_free()


func _spawn_death_burst() -> void:
	var parent := get_parent()
	if parent == null or not ResourceLoader.exists("res://assets/images/effects/hit_burst_sheet.png"):
		return
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/images/effects/hit_burst_sheet.png")
	spr.hframes = 4
	spr.frame = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.global_position = global_position
	spr.scale = Vector2(2.6, 2.6)
	parent.add_child(spr)
	var tw := spr.create_tween()
	tw.tween_property(spr, "frame", 3, 0.28)
	tw.tween_callback(spr.queue_free)


func _emit_hud_update() -> void:
	if boss_data == null:
		return
	var phase_str := "FASE %d/%d" % [_phase, _max_phases]
	if _phase >= _max_phases:
		phase_str = "¡FASE FINAL!"
	var idx := mini(_phase - 1, maxi(0, boss_data.patterns.size() - 1))
	var fallback_atk: String = boss_data.patterns[idx] if not boss_data.patterns.is_empty() else "Emboscada"
	var atk: String = _last_attack_label if not _last_attack_label.is_empty() else fallback_atk
	var adapt_tag := _adaptation.get_adaptation_tag()
	if adapt_tag != "BALANCED":
		atk = "%s [%s]" % [atk, adapt_tag]
	health_changed.emit(current_health, max_health, phase_str, atk)
