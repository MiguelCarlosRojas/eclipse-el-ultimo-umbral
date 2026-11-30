class_name EnemyAIController
extends RefCounted

## Perception, Memory, 12-Factor Context Builder, Squad Coordination,
## and Biome-Specific Tactical AI supporting Scout, Turret, Wraith, and Sentinel.

enum AIState {
	PATROL,
	INVESTIGATE,
	PURSUE,
	FLANK,
	TELEGRAPH,
	ATTACK,
	RETREAT,
	DEFEND,
}

const BIOME_MODIFIERS := {
	"forest": {"stealth_ambush": true, "aggro_range": 430.0, "speed_mult": 1.05, "flank_bias": 0.45},
	"tides": {"aggro_range": 480.0, "speed_mult": 1.08, "flank_bias": 0.40},
	"mines": {"high_ground_rush": true, "aggro_range": 460.0, "speed_mult": 1.12, "flank_bias": 0.35},
	"hospital": {"ambush_burst": true, "aggro_range": 510.0, "speed_mult": 1.15, "flank_bias": 0.55},
	"crimson": {"coord_fire": true, "aggro_range": 540.0, "speed_mult": 1.18, "flank_bias": 0.50},
	"graveyard": {"phase_blink": true, "aggro_range": 520.0, "speed_mult": 1.16, "flank_bias": 0.62},
	"cathedral": {"defensive_phalanx": true, "aggro_range": 550.0, "speed_mult": 1.12, "flank_bias": 0.30},
	"ice": {"ice_slide": true, "aggro_range": 560.0, "speed_mult": 1.24, "flank_bias": 0.50},
	"ruins": {"artillery_focus": true, "aggro_range": 600.0, "speed_mult": 1.22, "flank_bias": 0.58},
	"citadel": {"tactical_sync": true, "aggro_range": 640.0, "speed_mult": 1.28, "flank_bias": 0.72},
	"archive": {"sound_sensitive": true, "aggro_range": 620.0, "speed_mult": 1.22, "flank_bias": 0.65},
	"sanatorium": {"erratic_surge": true, "aggro_range": 600.0, "speed_mult": 1.26, "flank_bias": 0.68},
	"train": {"relentless_rush": true, "aggro_range": 650.0, "speed_mult": 1.32, "flank_bias": 0.55},
	"garden": {"mirror_flank": true, "aggro_range": 610.0, "speed_mult": 1.24, "flank_bias": 0.76},
	"cosmic": {"void_warp": true, "aggro_range": 700.0, "speed_mult": 1.34, "flank_bias": 0.80},
}

var state: AIState = AIState.PATROL
var biome: String = "forest"
var archetype: String = "scout"
var difficulty: float = 1.0
var coordination: float = 0.25

var has_los: bool = false
var last_known_player_pos: Vector2 = Vector2.ZERO
var memory_timer: float = 0.0
var sound_alert_timer: float = 0.0
var state_timer: float = 0.0
var flank_side: float = 1.0
var current_spec: ProceduralAttackEngine.AttackSpec = null
var recent_hashes: Array[int] = []
var family_cooldowns: Dictionary = {} # family -> remaining decay score
var rng := RandomNumberGenerator.new()

# Player recent behavior tracker (fair observable reactions)
var _obs_close: float = 0.0
var _obs_ranged: float = 0.0
var _obs_air: float = 0.0
var _last_attack_family: String = ""
var decision_count: int = 0
var repeat_count: int = 0
var family_distribution: Dictionary = {}


func configure(p_archetype: String, p_biome: String, p_difficulty: float, p_coord: float, seed_val: int) -> void:
	archetype = p_archetype
	biome = p_biome
	difficulty = p_difficulty
	coordination = p_coord
	rng.seed = seed_val
	flank_side = 1.0 if (seed_val % 2 == 0) else -1.0


func check_line_of_sight(enemy_pos: Vector2, facing_dir: float, player: Node2D, world_space: PhysicsDirectSpaceState2D) -> bool:
	if player == null or world_space == null:
		return false
	var bmeta: Dictionary = BIOME_MODIFIERS.get(biome, BIOME_MODIFIERS["forest"])
	var max_dist := float(bmeta.get("aggro_range", 480.0))
	var delta := player.global_position - enemy_pos
	var dist := delta.length()
	if dist > max_dist:
		return false
	if dist > 110.0 and signf(delta.x) != signf(facing_dir) and memory_timer <= 0.0 and sound_alert_timer <= 0.0:
		return false

	var query := PhysicsRayQueryParameters2D.create(enemy_pos + Vector2(0, -10), player.global_position + Vector2(0, -10), 1)
	var hit := world_space.intersect_ray(query)
	return hit.is_empty()


func receive_sound_stimulus(sound_pos: Vector2, hear_radius: float, enemy_pos: Vector2) -> void:
	var bonus := 1.35 if bool(BIOME_MODIFIERS.get(biome, {}).get("sound_sensitive", false)) else 1.0
	if enemy_pos.distance_to(sound_pos) <= hear_radius * bonus:
		last_known_player_pos = sound_pos
		sound_alert_timer = 3.2
		if state == AIState.PATROL:
			state = AIState.INVESTIGATE
			state_timer = 3.2


func update_perception(enemy: CharacterBody2D, facing_dir: float, player: Node2D, delta: float) -> void:
	if memory_timer > 0.0:
		memory_timer = maxf(0.0, memory_timer - delta)
	if sound_alert_timer > 0.0:
		sound_alert_timer = maxf(0.0, sound_alert_timer - delta)
	if state_timer > 0.0:
		state_timer = maxf(0.0, state_timer - delta)

	for fk in family_cooldowns.keys():
		var nv := float(family_cooldowns[fk]) - delta * 0.45
		if nv <= 0.0:
			family_cooldowns.erase(fk)
		else:
			family_cooldowns[fk] = nv

	if player != null:
		var d := enemy.global_position.distance_to(player.global_position)
		if d <= 135.0:
			_obs_close += delta
		elif d >= 280.0:
			_obs_ranged += delta
		if "velocity" in player and absf(player.velocity.y) > 90.0:
			_obs_air += delta
		var dec := maxf(0.0, 1.0 - delta * 0.12)
		_obs_close *= dec
		_obs_ranged *= dec
		_obs_air *= dec

	var world_space := enemy.get_world_2d().direct_space_state if enemy.is_inside_tree() else null
	has_los = check_line_of_sight(enemy.global_position, facing_dir, player, world_space)
	if has_los and player != null:
		last_known_player_pos = player.global_position
		memory_timer = 4.2 + coordination * 2.0
		if state in [AIState.PATROL, AIState.INVESTIGATE]:
			var roll := rng.randf()
			var flank_prob := float(BIOME_MODIFIERS.get(biome, {}).get("flank_bias", 0.35)) * coordination
			if archetype == "sentinel" and roll < 0.28:
				state = AIState.DEFEND
			elif archetype != "turret" and roll < flank_prob:
				state = AIState.FLANK
			else:
				state = AIState.PURSUE
	elif memory_timer <= 0.0 and sound_alert_timer <= 0.0 and not (state in [AIState.TELEGRAPH, AIState.ATTACK]):
		state = AIState.PATROL
	elif memory_timer > 0.0 and state in [AIState.PURSUE, AIState.FLANK]:
		state = AIState.INVESTIGATE


func get_recent_player_behavior() -> String:
	if _obs_air > 1.4:
		return "PLAYER_AIR"
	if _obs_close > _obs_ranged + 1.5:
		return "PLAYER_CLOSE"
	if _obs_ranged > _obs_close + 1.8:
		return "PLAYER_RANGED"
	return "BALANCED"


func build_combat_context(enemy: CharacterBody2D, player: Node2D, facing_dir: float, recovery_ready: bool = true) -> Dictionary:
	var p_pos := player.global_position if player != null else (enemy.global_position + Vector2(facing_dir * 200.0, 0.0))
	var dist := enemy.global_position.distance_to(p_pos)
	var dir_to_p := signf(p_pos.x - enemy.global_position.x)
	if dir_to_p == 0.0:
		dir_to_p = facing_dir
	var rel_y := p_pos.y - enemy.global_position.y

	var obs_ahead := false
	var can_backstab := false
	var world_space := enemy.get_world_2d().direct_space_state if enemy.is_inside_tree() else null
	if world_space != null:
		var fwd_q := PhysicsRayQueryParameters2D.create(enemy.global_position, enemy.global_position + Vector2(dir_to_p * 74.0, 0.0), 1)
		obs_ahead = not world_space.intersect_ray(fwd_q).is_empty()
		var back_target := p_pos + Vector2(dir_to_p * 70.0, -8.0)
		var back_pt := PhysicsPointQueryParameters2D.new()
		back_pt.position = back_target
		back_pt.collision_mask = 1
		can_backstab = world_space.intersect_point(back_pt, 1).is_empty() and not obs_ahead
	else:
		can_backstab = true

	var hp_ratio := 1.0
	if "health" in enemy and "max_health" in enemy and int(enemy.max_health) > 0:
		hp_ratio = clampf(float(enemy.health) / float(enemy.max_health), 0.0, 1.0)
	var phase := 1 if hp_ratio > 0.68 else (2 if hp_ratio > 0.34 else 3)

	return {
		"distance": dist,
		"direction": dir_to_p,
		"relative_height": rel_y,
		"combat_state": AIState.keys()[state],
		"family_cooldowns": family_cooldowns,
		"recovery_ready": recovery_ready,
		"enemy_position": enemy.global_position,
		"obstacle_ahead": obs_ahead,
		"geometry_behind_player": can_backstab,
		"on_floor": enemy.is_on_floor() if archetype != "wraith" and archetype != "turret" else true,
		"biome": biome,
		"difficulty": difficulty,
		"health_ratio": hp_ratio,
		"phase": phase,
		"recent_player_behavior": get_recent_player_behavior(),
	}


func alert_nearby_allies(enemy: CharacterBody2D) -> void:
	if coordination < 0.08 or enemy.get_tree() == null:
		return
	var call_range := 240.0 + coordination * 220.0
	for other in enemy.get_tree().get_nodes_in_group("enemies"):
		if other != enemy and is_instance_valid(other) and other is Node2D:
			if enemy.global_position.distance_to((other as Node2D).global_position) <= call_range:
				if other.has_method("on_sound_alert"):
					other.on_sound_alert(last_known_player_pos, call_range)


func pick_next_attack(enemy: CharacterBody2D, player: Node2D, facing_dir: float = 1.0) -> ProceduralAttackEngine.AttackSpec:
	var ctx := build_combat_context(enemy, player, facing_dir, true)
	var space := enemy.get_world_2d().direct_space_state if enemy.is_inside_tree() else null
	current_spec = ProceduralAttackEngine.generate_enemy_attack_with_context(
		archetype, ctx, rng, recent_hashes, space
	)
	decision_count += 1
	if current_spec != null:
		if current_spec.family == _last_attack_family:
			repeat_count += 1
		_last_attack_family = current_spec.family
		family_cooldowns[current_spec.family] = 2.4
		family_distribution[current_spec.family] = int(family_distribution.get(current_spec.family, 0)) + 1
	return current_spec


func get_biome_speed_multiplier() -> float:
	return float(BIOME_MODIFIERS.get(biome, {}).get("speed_mult", 1.0))
