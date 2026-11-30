class_name PlayerCombatController
extends Node

## Dedicated Combat State & Execution Controller for Player:
## Drives Unarmed 3-hit combos, Air Kicks, Heavy Shield-Breakers, Dodging,
## and all 15-world Weapons cleanly from WeaponData / AttackData resources.

enum CombatState {
	IDLE,
	MOVING,
	JUMPING,
	FALLING,
	UNARMED_ATTACK,
	ARMED_ATTACK,
	HEAVY_ATTACK,
	AIR_ATTACK,
	SPECIAL_ATTACK,
	DODGING,
	HURT,
	DEAD,
}

var current_state: CombatState = CombatState.IDLE
var combo_step: int = 0
var _combo_reset_timer: float = 0.0


func tick(delta: float) -> void:
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			combo_step = 0


func update_locomotion_state(player: CharacterBody2D, is_locked: bool) -> void:
	if player.lives <= 0:
		current_state = CombatState.DEAD
		return
	if is_locked:
		return
	if not player.is_on_floor():
		current_state = CombatState.FALLING if player.velocity.y > 40.0 else CombatState.JUMPING
	elif absf(player.velocity.x) > 15.0:
		current_state = CombatState.MOVING
	else:
		current_state = CombatState.IDLE


func can_initiate_attack(player: CharacterBody2D) -> bool:
	return player.lives > 0 and current_state != CombatState.HURT and current_state != CombatState.DEAD and current_state != CombatState.DODGING


func execute_attack(player: CharacterBody2D, kind: String) -> float:
	if not can_initiate_attack(player):
		return 0.0
	var wm := player.get_node_or_null("/root/WeaponManager")
	var wp: WeaponData = wm.get_active_weapon_profile() if wm != null else WeaponData.new()
	var is_unarmed := (wp.weapon_id == "unarmed")

	var atk: AttackData = wp.primary_attack
	match kind:
		"heavy":
			atk = wp.secondary_attack if wp.secondary_attack != null else wp.primary_attack
			current_state = CombatState.HEAVY_ATTACK
		"air":
			atk = wp.air_attack if wp.air_attack != null else wp.primary_attack
			current_state = CombatState.AIR_ATTACK
		"special":
			atk = wp.special_attack if wp.special_attack != null else wp.primary_attack
			current_state = CombatState.SPECIAL_ATTACK
		_:
			current_state = CombatState.UNARMED_ATTACK if is_unarmed else CombatState.ARMED_ATTACK

	var combo_mult := 1.0
	if kind == "primary" and not wp.combo_multipliers.is_empty():
		combo_mult = wp.combo_multipliers[combo_step % wp.combo_multipliers.size()]
		combo_step = (combo_step + 1) % wp.combo_multipliers.size()
		_combo_reset_timer = 0.85

	var ch := NarrativeManager.get_playable_character(SaveManager.selected_character_id)
	var base_dmg := ProgressionManager.get_total_damage() + int(ch.get("bonus_damage", 0))
	var is_crit := randf() < ProgressionManager.get_crit_chance()
	var crit_mult := ProgressionManager.get_crit_damage_multiplier() if is_crit else 1.0
	var style_mult := 1.0
	if is_unarmed:
		style_mult *= (float(ch.get("unarmed_mult", 1.0)) + ProgressionManager.get_skill_effect("unarmed_dmg_pct"))
	if kind == "air":
		style_mult *= (float(ch.get("air_dmg_mult", 1.0)) + ProgressionManager.get_skill_effect("air_dmg_pct"))
	elif kind == "heavy":
		style_mult *= (1.0 + ProgressionManager.get_skill_effect("heavy_dmg_pct"))
	elif kind == "special":
		style_mult *= (float(ch.get("special_dmg_mult", 1.0)) + ProgressionManager.get_skill_effect("special_dmg_pct"))
	elif atk.pattern == "RANGED_PROJ":
		style_mult *= (float(ch.get("ranged_mult", 1.0)) + ProgressionManager.get_skill_effect("ranged_dmg_pct"))
	var fury := float(ch.get("low_hp_fury", 0.0))
	if fury > 0.0 and "health" in player and "max_health" in player and float(player.health) < float(player.max_health) * 0.5:
		style_mult *= (1.0 + fury)

	var raw_dmg := float(base_dmg) * atk.damage_mult * combo_mult * style_mult * crit_mult
	var final_dmg := maxi(5, int(round(raw_dmg)))
	var stun := atk.stun_duration + ProgressionManager.get_skill_effect("stun_add") + float(ch.get("stun_bonus", 0.0))
	var dir_x := 1.0 if player.facing_right else -1.0

	if atk.dash_speed > 0.0:
		player.velocity.x = dir_x * atk.dash_speed

	# Execute Melee / Nova / Dash hitbox AND optional accompanying projectiles
	var pattern := atk.pattern
	if pattern in ["MELEE_ARC", "MELEE_SLAM", "MELEE_WHIP", "MELEE_DASH", "MAGIC_NOVA"]:
		_perform_melee_strike(player, atk, final_dmg, is_crit, stun, dir_x, wp.weapon_id, kind)
		MeleeSlashFX.spawn(
			player.get_parent(),
			player.global_position + Vector2(dir_x * 24.0, -4.0),
			player.facing_right,
			atk.range_px,
			atk.tint,
			pattern
		)
	if pattern == "RANGED_PROJ" or (atk.projectile_count > 0 and atk.projectile_speed > 0.0):
		var pcount := maxi(1, atk.projectile_count)
		var spd := atk.projectile_speed if atk.projectile_speed > 0.0 else 680.0
		var half_spread := deg_to_rad(atk.spread_deg) * 0.5
		var rng_extra := float(ch.get("ranged_mult", 1.0)) + ProgressionManager.get_skill_effect("ranged_dmg_pct")
		for i in range(pcount):
			var ang := 0.0 if pcount == 1 else lerpf(-half_spread, half_spread, float(i) / float(pcount - 1))
			var v := Vector2(dir_x, 0.0).rotated(ang)
			player.shoot_requested.emit(
				player.global_position + v * 28.0 + Vector2(0, -4),
				v * spd,
				int(round(float(final_dmg) * (rng_extra if pattern != "RANGED_PROJ" else 1.0))),
				atk.tint,
				is_crit,
				stun,
				atk.status_effect,
				atk.lifesteal,
				atk.breaks_shield
			)

	if kind == "special" and ProgressionManager.has_skill("com_4"):
		player.special_shockwave_requested.emit(player.global_position, final_dmg)

	AudioManager.play_sfx(atk.sfx_path, 45, 0.92 + float(combo_step) * 0.08)
	var combo_spd := maxf(0.5, float(ch.get("combo_speed_mult", 1.0)) + ProgressionManager.get_skill_effect("combo_speed_pct"))
	return atk.cooldown / combo_spd


func _perform_melee_strike(player: CharacterBody2D, atk: AttackData, final_dmg: int, is_crit: bool, stun: float, dir_x: float, weapon_id: String = "unarmed", kind: String = "primary") -> void:
	var tree := player.get_tree()
	if tree == null:
		return
	var ch := NarrativeManager.get_playable_character(SaveManager.selected_character_id)
	var boss_mult := float(ch.get("boss_dmg_mult", 1.0)) + ProgressionManager.get_skill_effect("boss_dmg_pct")
	var exec_mult := 1.0 + ProgressionManager.get_skill_effect("execute_bonus_pct")
	var kb_mult := float(ch.get("knockback_mult", 1.0))
	var style_leech := int(ch.get("lifesteal_bonus", 0)) + int(round(ProgressionManager.get_skill_effect("lifesteal_add")))
	var is_nova := (atk.pattern == "MAGIC_NOVA")
	var reach := atk.range_px
	var vert_tol := maxf(54.0, atk.hitbox_size.y * 0.85)
	var hits := 0
	var primary_target: Node2D = null
	var primary_killed := false
	for group_name in ["enemies", "bosses"]:
		for n in tree.get_nodes_in_group(group_name):
			if not (n is Node2D) or not n.has_method("take_damage"):
				continue
			var delta_v := (n as Node2D).global_position - player.global_position
			var in_front := true if is_nova else ((delta_v.x * dir_x) >= -18.0)
			if not in_front:
				continue
			if absf(delta_v.x) <= reach + 24.0 and absf(delta_v.y) <= vert_tol:
				var kb_dir := signf(delta_v.x) if is_nova and absf(delta_v.x) > 4.0 else dir_x
				if atk.breaks_shield and n.has_method("break_shield"):
					n.break_shield()
				if not atk.status_effect.is_empty() and n.has_method("apply_status_effect"):
					n.apply_status_effect(atk.status_effect)
				var is_exec := false
				if "health" in n and "max_health" in n and int(n.max_health) > 0:
					is_exec = float(n.health) / float(n.max_health) <= 0.35
				elif "current_health" in n and "max_health" in n and int(n.max_health) > 0:
					is_exec = float(n.current_health) / float(n.max_health) <= 0.35
				var target_dmg := int(round(float(final_dmg) * (boss_mult if group_name == "bosses" else 1.0) * (exec_mult if is_exec else 1.0)))
				n.take_damage(target_dmg, stun, is_crit, kb_dir * atk.knockback * kb_mult)
				var is_killed := ("health" in n and int(n.health) <= 0) or ("current_health" in n and int(n.current_health) <= 0)
				if primary_target == null:
					primary_target = n as Node2D
					primary_killed = is_killed
				var txt := "¡CRÍT %d!" % target_dmg if is_crit else "%d" % target_dmg
				FloatingText.spawn(player.get_parent(), (n as Node2D).global_position - Vector2(0, 18), txt, atk.tint if not is_crit else Color(0.98, 0.82, 0.30), is_crit)
				hits += 1
	if hits > 0:
		AudioManager.play_sfx("res://assets/audio/sound_effects/hit.wav")
		var total_leech := atk.lifesteal + style_leech
		if total_leech > 0 and player.has_method("heal"):
			player.heal(total_leech)
			FloatingText.spawn(player.get_parent(), player.global_position - Vector2(0, 26), "+%d HP" % total_leech, Color(0.32, 0.92, 0.56))
		if primary_target != null and is_instance_valid(primary_target):
			var stage := tree.get_first_node_in_group("combat_3d_stage")
			if stage != null and stage.has_method("trigger_melee_clash"):
				stage.trigger_melee_clash(primary_target, weapon_id, kind, atk.pattern, combo_step, player.facing_right, final_dmg, is_crit, atk.tint, primary_killed)
