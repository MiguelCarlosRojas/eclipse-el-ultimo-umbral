extends CharacterBody2D

## Playable 2D Hero with separated Skin vs Weapon layers:
## - When unarmed: renders purely unarmed sprites (zero weapons in hand), full martial arts
##   moveset (3-hit punch/kick combo, air kick, guard-breaker heavy strike, dodge, void pulse).
## - When a weapon is genuinely obtained & equipped: shows the weapon in hand, switches
##   animation set & modular WeaponData / AttackData combat behaviors cleanly.

signal health_changed(hp: int, max_hp: int, lives: int)
signal special_cooldown_changed(remaining: float, total: float)
signal invulnerability_changed(active: bool)
signal player_died_all_lives
signal shoot_requested(pos: Vector2, vel: Vector2, damage: int, tint: Color, is_crit: bool, stun: float, status_effect: String, lifesteal: int, breaks_shield: bool)
signal special_shockwave_requested(pos: Vector2, damage: int)

const GRAVITY := 1180.0
const BASE_SPEED := 270.0
const BASE_JUMP := -575.0 # Peak ~140px (> 2 tiles = 128px with generous platform clearance)
const SPECIAL_COOLDOWN := 4.0

var max_health: int = 100
var health: int = 100
var lives: int = 3
var facing_right: bool = true

var _invuln_timer: float = 0.0
var _was_invuln: bool = false
var _attack_timer: float = 0.0
var _special_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_dir: float = 1.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _pause_guard_timer: float = 0.0
var _jumps_remaining: int = 1
var _regen_timer: float = 0.0
var _action_lock_timer: float = 0.0
var _last_breath_used: bool = false
var _spawn_pos: Vector2 = Vector2(128, 610)
var _last_level: int = 1
var _base_tint: Color = Color.WHITE
var ice_slippery: bool = false
var _chill_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick: float = 0.0
var _shock_timer: float = 0.0
var _armor_break_timer: float = 0.0

var combat_controller: PlayerCombatController

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var weapon_sprite: Sprite2D = $WeaponSprite
@onready var camera: Camera2D = $Camera2D
@onready var lantern: PointLight2D = $LanternLight


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	_spawn_pos = global_position
	_last_level = ProgressionManager.level
	combat_controller = PlayerCombatController.new()
	combat_controller.name = "CombatController"
	add_child(combat_controller)

	ProgressionManager.inventory_changed.connect(_refresh_appearance)
	ProgressionManager.progression_changed.connect(_on_progression_updated)
	ProgressionManager.skills_changed.connect(_sync_max_health_preserve_hp)
	_build_sprite_frames()
	_init_stats()
	_refresh_appearance()


func _has_equipped_weapon() -> bool:
	var eq_w := ProgressionManager.get_equipped_weapon()
	return eq_w != null and ProgressionManager.has_item(eq_w.id)


func _sync_max_health_preserve_hp() -> void:
	var ch := NarrativeManager.get_playable_character(SaveManager.selected_character_id)
	var new_max := 100 + int(ch.get("bonus_hp", 0)) + ProgressionManager.get_bonus_max_health()
	var diff := maxi(0, new_max - max_health)
	max_health = new_max
	health = mini(max_health, health + diff)
	health_changed.emit(health, max_health, lives)


func _on_progression_updated() -> void:
	if ProgressionManager.level > _last_level:
		_last_level = ProgressionManager.level
		_init_stats()
		FloatingText.spawn(get_parent(), global_position, "¡NIVEL %d!" % ProgressionManager.level, Color(0.98, 0.82, 0.35), true)


func _build_sprite_frames() -> void:
	var sf := SpriteFrames.new()
	var armed_defs := {
		"armed_idle": {"src": "idle", "count": 4, "fps": 7.0, "loop": true},
		"armed_walk": {"src": "walk", "count": 4, "fps": 11.0, "loop": true},
		"armed_run": {"src": "walk", "count": 4, "fps": 15.0, "loop": true},
		"armed_attack": {"src": "attack", "count": 4, "fps": 15.0, "loop": false},
		"armed_jump": {"src": "jump", "count": 1, "fps": 8.0, "loop": false},
		"armed_fall": {"src": "jump", "count": 1, "fps": 8.0, "loop": false},
		"armed_hurt": {"src": "hurt", "count": 1, "fps": 8.0, "loop": false},
		"armed_death": {"src": "hurt", "count": 1, "fps": 6.0, "loop": false},
		"armed_special": {"src": "special", "count": 1, "fps": 8.0, "loop": false},
		"armed_interact": {"src": "interact", "count": 1, "fps": 8.0, "loop": false},
		"armed_victory": {"src": "victory", "count": 1, "fps": 6.0, "loop": true},
	}
	for aname: String in armed_defs.keys():
		var meta: Dictionary = armed_defs[aname]
		sf.add_animation(aname)
		sf.set_animation_speed(aname, float(meta["fps"]))
		sf.set_animation_loop(aname, bool(meta["loop"]))
		for i in range(int(meta["count"])):
			var path := "res://assets/images/characters/protagonist/protagonist_%s_%d.png" % [str(meta["src"]), i]
			if ResourceLoader.exists(path):
				sf.add_frame(aname, load(path))

	var unarmed_defs := {
		"unarmed_idle": {"src": "idle", "count": 4, "fps": 7.0, "loop": true},
		"unarmed_walk": {"src": "walk", "count": 4, "fps": 11.0, "loop": true},
		"unarmed_run": {"src": "walk", "count": 4, "fps": 15.0, "loop": true},
		"unarmed_jump": {"src": "jump", "count": 1, "fps": 8.0, "loop": false},
		"unarmed_fall": {"src": "fall", "count": 1, "fps": 8.0, "loop": false},
		"unarmed_hurt": {"src": "hurt", "count": 1, "fps": 8.0, "loop": false},
		"unarmed_death": {"src": "death", "count": 1, "fps": 6.0, "loop": false},
		"unarmed_special": {"src": "special", "count": 1, "fps": 8.0, "loop": false},
		"unarmed_interact": {"src": "interact", "count": 1, "fps": 8.0, "loop": false},
		"unarmed_victory": {"src": "victory", "count": 1, "fps": 6.0, "loop": true},
		"unarmed_attack_0": {"src": "attack", "count": 1, "fps": 14.0, "loop": false},
		"unarmed_air": {"src": "air", "count": 1, "fps": 10.0, "loop": false},
	}
	for u_name: String in unarmed_defs.keys():
		var umeta: Dictionary = unarmed_defs[u_name]
		sf.add_animation(u_name)
		sf.set_animation_speed(u_name, float(umeta["fps"]))
		sf.set_animation_loop(u_name, bool(umeta["loop"]))
		for i in range(int(umeta["count"])):
			var upath := "res://assets/images/characters/protagonist/unarmed/protagonist_unarmed_%s_%d.png" % [str(umeta["src"]), i]
			if ResourceLoader.exists(upath):
				sf.add_frame(u_name, load(upath))
	for step_i in range(3):
		var cname := "unarmed_attack_%d" % step_i
		if not sf.has_animation(cname):
			sf.add_animation(cname)
			sf.set_animation_speed(cname, 12.0)
			sf.set_animation_loop(cname, false)
			var cpath := "res://assets/images/characters/protagonist/unarmed/protagonist_unarmed_attack_%d.png" % step_i
			if ResourceLoader.exists(cpath):
				sf.add_frame(cname, load(cpath))

	anim_sprite.sprite_frames = sf
	anim_sprite.play("unarmed_idle")


func _init_stats() -> void:
	var ch := NarrativeManager.get_playable_character(SaveManager.selected_character_id)
	var char_hp := int(ch.get("bonus_hp", 0))
	max_health = 100 + char_hp + ProgressionManager.get_bonus_max_health()
	health = max_health
	lives = 3
	health_changed.emit(health, max_health, lives)


func _refresh_appearance() -> void:
	# Skin & Armor modulate visual tint ONLY — never grant a weapon
	var st := ProgressionManager.get_active_style()
	var style_tint := Color.WHITE.lerp(Color(str(st.get("accent_color", "#ffffff"))), 0.14)
	var eq_a := ProgressionManager.get_equipped_armor()
	if eq_a != null and eq_a.id != "armor_cloth_jacket":
		_base_tint = eq_a.tint.lightened(0.32).lerp(style_tint, 0.35)
	else:
		_base_tint = style_tint
	anim_sprite.modulate = _base_tint

	# Weapon visual layer strictly requires BOTH ownership and active equipment
	var eq_w := ProgressionManager.get_equipped_weapon()
	if eq_w != null and ProgressionManager.has_item(eq_w.id) and ResourceLoader.exists(eq_w.icon):
		weapon_sprite.texture = load(eq_w.icon)
		weapon_sprite.visible = true
	else:
		weapon_sprite.texture = null
		weapon_sprite.visible = false

	lantern.enabled = bool(SaveManager.graphics_settings.get("shadows", true))
	_update_animation_state()


func set_stage_limits(limit_right_px: int, limit_bottom_px: int, dark_mode: bool) -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = limit_right_px
	camera.limit_bottom = limit_bottom_px
	lantern.energy = 1.15 if dark_mode else 0.35


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		_jump_buffer_timer = 0.0
		_pause_guard_timer = 0.14
		if Input.is_action_pressed(&"jump"):
			Input.action_release(&"jump")


func _physics_process(delta: float) -> void:
	if _pause_guard_timer > 0.0:
		_pause_guard_timer = maxf(0.0, _pause_guard_timer - delta)
	combat_controller.tick(delta)

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		anim_sprite.modulate = _base_tint
		anim_sprite.modulate.a = 0.42 if int(_invuln_timer * 18.0) % 2 == 0 else 1.0
	elif _chill_timer > 0.0:
		anim_sprite.modulate = _base_tint.lerp(Color(0.55, 0.85, 1.0), 0.45)
	elif _burn_timer > 0.0:
		anim_sprite.modulate = _base_tint.lerp(Color(1.0, 0.50, 0.25), 0.45)
	else:
		anim_sprite.modulate = _base_tint
		anim_sprite.modulate.a = 1.0

	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
	if _shock_timer > 0.0:
		_shock_timer = maxf(0.0, _shock_timer - delta)
	if _armor_break_timer > 0.0:
		_armor_break_timer = maxf(0.0, _armor_break_timer - delta)
	if _burn_timer > 0.0:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick += delta
		if _burn_tick >= 0.85 and lives > 0:
			_burn_tick = 0.0
			health = maxi(1, health - 3)
			health_changed.emit(health, max_health, lives)
			FloatingText.spawn(get_parent(), global_position - Vector2(0, 14), "-3 QUEMADURA", Color(1.0, 0.48, 0.22), false)
	var now_inv := _invuln_timer > 0.0
	if now_inv != _was_invuln:
		_was_invuln = now_inv
		invulnerability_changed.emit(now_inv)

	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _action_lock_timer > 0.0:
		_action_lock_timer -= delta
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _special_timer > 0.0:
		_special_timer = maxf(0.0, _special_timer - delta)
		special_cooldown_changed.emit(_special_timer, SPECIAL_COOLDOWN)

	var regen_amt := int(round(ProgressionManager.get_skill_effect("regen_flat")))
	if regen_amt > 0 and health < max_health:
		_regen_timer += delta
		if _regen_timer >= 10.0:
			_regen_timer = 0.0
			heal(regen_amt)

	if is_on_floor():
		_coyote_timer = 0.13
		_jumps_remaining = 2 if ProgressionManager.has_skill("exp_3") else 1
	else:
		_coyote_timer -= delta
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)

	if _pause_guard_timer <= 0.0 and Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = 0.12
	elif _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var dir := Input.get_axis(&"move_left", &"move_right")
	var ch := NarrativeManager.get_playable_character(SaveManager.selected_character_id)
	var move_spd := BASE_SPEED + float(ch.get("bonus_speed", 0)) + ProgressionManager.get_total_speed_bonus()
	if _chill_timer > 0.0:
		move_spd *= 0.68
	if _shock_timer > 0.0:
		move_spd *= 0.45

	if _dodge_timer > 0.0:
		_dodge_timer -= delta
		velocity.x = _dodge_dir * (move_spd * 1.95)
	elif dir != 0.0:
		facing_right = dir > 0.0
		var ice_factor := 0.35 if ice_slippery else 1.0
		var accel := (12.5 if is_on_floor() else 7.8) * ice_factor
		velocity.x = move_toward(velocity.x, dir * move_spd, move_spd * accel * delta)
		anim_sprite.flip_h = not facing_right
		weapon_sprite.position.x = 22.0 if facing_right else -22.0
		weapon_sprite.flip_h = not facing_right
	else:
		var stop_factor := 0.25 if ice_slippery else 1.0
		velocity.x = move_toward(velocity.x, 0.0, move_spd * 11.0 * stop_factor * delta)

	if Input.is_action_just_pressed(&"dodge") and _dodge_cooldown <= 0.0 and lives > 0:
		_perform_dodge()

	if _jump_buffer_timer > 0.0 and (_coyote_timer > 0.0 or _jumps_remaining > 0):
		if _coyote_timer <= 0.0 and not is_on_floor():
			_jumps_remaining = maxi(0, _jumps_remaining - 1)
		else:
			_jumps_remaining = 1 if ProgressionManager.has_skill("exp_3") else 0
		velocity.y = BASE_JUMP * ProgressionManager.get_jump_multiplier()
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		AudioManager.play_sfx("res://assets/audio/sound_effects/jump.wav")

	if Input.is_action_pressed(&"attack") and _attack_timer <= 0.0:
		_fire_attack()
	elif Input.is_action_just_pressed(&"heavy_attack") and _attack_timer <= 0.0:
		_fire_heavy_attack()

	if Input.is_action_just_pressed(&"special_ability") and _special_timer <= 0.0:
		_fire_special()

	if Input.is_action_just_pressed(&"use_item"):
		_use_quick_item()

	move_and_slide()
	combat_controller.update_locomotion_state(self, _action_lock_timer > 0.0 or _dodge_timer > 0.0)
	_update_animation_state()

	if global_position.y > float(camera.limit_bottom + 120):
		global_position = _spawn_pos
		velocity = Vector2.ZERO
		take_damage(25)


func _perform_dodge() -> void:
	var st := ProgressionManager.get_active_style()
	var cd_mult := float(st.get("dodge_cd_mult", 1.0)) * clampf(1.0 - ProgressionManager.get_skill_effect("dodge_cd_pct"), 0.40, 1.0)
	var evade_label := str(st.get("evade_name", "Esquiva")).to_upper()
	_dodge_timer = 0.22
	_dodge_cooldown = 0.72 * cd_mult
	_invuln_timer = maxf(_invuln_timer, 0.28 + ProgressionManager.get_skill_effect("invuln_add"))
	_dodge_dir = 1.0 if facing_right else -1.0
	combat_controller.current_state = PlayerCombatController.CombatState.DODGING
	FloatingText.spawn(get_parent(), global_position - Vector2(0, 12), evade_label, Color(str(st.get("accent_color", "#bfd8f5"))), false)
	AudioManager.play_sfx("res://assets/audio/sound_effects/jump.wav", 60, 1.35, -4.0)
	var stage3d := get_tree().get_first_node_in_group("combat_3d_stage")
	if stage3d != null and stage3d.has_method("play_hero_3d_dodge"):
		stage3d.play_hero_3d_dodge()


func _anim_prefix() -> String:
	return "armed_" if _has_equipped_weapon() else "unarmed_"


func _update_animation_state() -> void:
	if _action_lock_timer > 0.0:
		return
	var pref := _anim_prefix()
	if lives <= 0:
		if anim_sprite.animation != pref + "death":
			anim_sprite.play(pref + "death")
		return
	if not is_on_floor():
		if velocity.y > 40.0 and anim_sprite.sprite_frames.has_animation(pref + "fall"):
			if anim_sprite.animation != pref + "fall":
				anim_sprite.play(pref + "fall")
		elif anim_sprite.sprite_frames.has_animation(pref + "jump") and anim_sprite.animation != pref + "jump":
			anim_sprite.play(pref + "jump")
	elif absf(velocity.x) >= 295.0 and anim_sprite.sprite_frames.has_animation(pref + "run"):
		if anim_sprite.animation != pref + "run":
			anim_sprite.play(pref + "run")
	elif absf(velocity.x) > 15.0:
		if anim_sprite.sprite_frames.has_animation(pref + "walk") and anim_sprite.animation != pref + "walk":
			anim_sprite.play(pref + "walk")
	else:
		if anim_sprite.sprite_frames.has_animation(pref + "idle") and anim_sprite.animation != pref + "idle":
			anim_sprite.play(pref + "idle")


func play_victory_pose() -> void:
	_action_lock_timer = 5.0
	var p := _anim_prefix() + "victory"
	if anim_sprite.sprite_frames.has_animation(p):
		anim_sprite.play(p)


func play_interact_pose() -> void:
	_action_lock_timer = 0.45
	var p := _anim_prefix() + "interact"
	if anim_sprite.sprite_frames.has_animation(p):
		anim_sprite.play(p)


func _animate_weapon_swing(duration: float, heavy: bool = false) -> void:
	if not weapon_sprite.visible:
		return
	var dir_s := 1.0 if facing_right else -1.0
	var tw := create_tween()
	tw.tween_property(weapon_sprite, "rotation", dir_s * (1.25 if heavy else 0.85), duration * 0.45)
	tw.tween_property(weapon_sprite, "rotation", 0.0, duration * 0.55)


func _fire_attack() -> void:
	var kind := "air" if not is_on_floor() else "primary"
	var step := combat_controller.combo_step
	var cd := combat_controller.execute_attack(self, kind)
	if cd <= 0.0:
		return
	_attack_timer = cd
	_action_lock_timer = minf(0.24, cd)
	if _has_equipped_weapon():
		anim_sprite.play("armed_attack")
		_animate_weapon_swing(minf(0.24, cd), false)
	elif kind == "air":
		anim_sprite.play("unarmed_air")
	else:
		anim_sprite.play("unarmed_attack_%d" % (step % 3))


func _fire_heavy_attack() -> void:
	var cd := combat_controller.execute_attack(self, "heavy")
	if cd <= 0.0:
		return
	_attack_timer = cd
	_action_lock_timer = minf(0.32, cd)
	if _has_equipped_weapon():
		anim_sprite.play("armed_attack")
		_animate_weapon_swing(0.30, true)
	else:
		anim_sprite.play("unarmed_attack_2")


func _fire_special() -> void:
	var cd := combat_controller.execute_attack(self, "special")
	if cd <= 0.0:
		return
	var st := ProgressionManager.get_active_style()
	var scd := SPECIAL_COOLDOWN * float(st.get("special_cd_mult", 1.0)) * clampf(1.0 - ProgressionManager.get_skill_effect("special_cd_pct"), 0.35, 1.0)
	_special_timer = scd
	_action_lock_timer = 0.35
	anim_sprite.play(_anim_prefix() + "special")
	if _has_equipped_weapon():
		_animate_weapon_swing(0.32, true)
	special_cooldown_changed.emit(_special_timer, scd)


func _use_quick_item() -> void:
	var cid := ProgressionManager.get_first_consumable_id()
	if cid.is_empty():
		NotificationManager.post("Sin consumibles", "No tienes pociones disponibles.", NotificationManager.Category.ITEM, false, "no_consumables", 3000)
		return
	var healed := ProgressionManager.consume_item(cid)
	if healed > 0:
		heal(healed)
		if cid == "elixir_loop_life":
			add_life()
		AudioManager.play_sfx("res://assets/audio/sound_effects/collect.wav")
		NotificationManager.post("Objeto usado", "Salud restaurada (+%d HP)" % healed, NotificationManager.Category.HEALTH, false, "heal_used", 1500)


func take_damage(raw_amount: int) -> void:
	if _invuln_timer > 0.0 or lives <= 0:
		return
	var def_reduction := 0 if _armor_break_timer > 0.0 else (ProgressionManager.get_total_defense() / 4)
	var reduced := maxi(4, raw_amount - def_reduction)
	reduced = maxi(4, int(round(float(reduced) * ProgressionManager.get_damage_reduction_multiplier())))

	health = maxi(0, health - reduced)
	_invuln_timer = 0.75 + ProgressionManager.get_skill_effect("invuln_add")
	_action_lock_timer = 0.22
	combat_controller.current_state = PlayerCombatController.CombatState.HURT
	velocity.x = (-220.0 if facing_right else 220.0)
	velocity.y = minf(velocity.y, -160.0)
	FloatingText.spawn(get_parent(), global_position, "-%d" % reduced, Color(0.96, 0.28, 0.34), true)
	anim_sprite.play(_anim_prefix() + "hurt")
	AudioManager.play_sfx("res://assets/audio/sound_effects/player_hurt.wav")
	_shake_camera()

	if health <= 0:
		if ProgressionManager.has_skill("surv_4") and not _last_breath_used:
			_last_breath_used = true
			health = 30
			NotificationManager.post("¡Último Aliento!", "Sobreviviste a un golpe letal (+30 HP).", NotificationManager.Category.SKILL, true)
			health_changed.emit(health, max_health, lives)
			return
		lives -= 1
		if lives <= 0:
			health_changed.emit(0, max_health, 0)
			combat_controller.current_state = PlayerCombatController.CombatState.DEAD
			player_died_all_lives.emit()
			return
		health = max_health
		NotificationManager.post("Vida perdida", "Te quedan %d vidas." % lives, NotificationManager.Category.HEALTH, true, "life_lost", 1500)
	else:
		var ratio := float(health) / float(maxf(1, max_health))
		if ratio <= 0.15:
			NotificationManager.post("¡Estás a punto de morir!", "Usa un consumible o aléjate del peligro.", NotificationManager.Category.HEALTH, true, "near_death", 5000)
		elif ratio <= 0.30:
			NotificationManager.post("Salud crítica", "Tu salud está por debajo del 30%.", NotificationManager.Category.HEALTH, false, "crit_hp", 6000)
		elif ratio <= 0.55:
			NotificationManager.post("Salud disminuyendo", "Cuida tus puntos de vida.", NotificationManager.Category.HEALTH, false, "low_hp", 8000)

	health_changed.emit(health, max_health, lives)


func apply_status_effect(effect: String) -> void:
	if lives <= 0:
		return
	var res_mult := clampf(1.0 - ProgressionManager.get_skill_effect("status_resist_pct"), 0.35, 1.0)
	match effect:
		"burn":
			_burn_timer = 2.6 * res_mult
			FloatingText.spawn(get_parent(), global_position - Vector2(0, 22), "QUEMADO", Color(1.0, 0.45, 0.18), false)
		"chill":
			_chill_timer = 2.4 * res_mult
			FloatingText.spawn(get_parent(), global_position - Vector2(0, 22), "RALENTIZADO", Color(0.50, 0.86, 1.0), false)
		"shock":
			_shock_timer = 0.55 * res_mult
			FloatingText.spawn(get_parent(), global_position - Vector2(0, 22), "ATURDIDO", Color(0.98, 0.90, 0.35), false)
		"armor_break":
			_armor_break_timer = 3.5 * res_mult
			FloatingText.spawn(get_parent(), global_position - Vector2(0, 22), "DEFENSA ROTA", Color(1.0, 0.62, 0.25), false)


func apply_external_impulse(impulse: Vector2) -> void:
	velocity += impulse


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health, lives)


func add_life() -> void:
	lives += 1
	NotificationManager.post("Nueva vida obtenida", "Vidas actuales: %d" % lives, NotificationManager.Category.HEALTH, true)
	health_changed.emit(health, max_health, lives)


func _shake_camera() -> void:
	if UIAnimator.is_reduced_motion() or not bool(SaveManager.graphics_settings.get("camera_shake", true)):
		return
	var tw := create_tween()
	tw.tween_property(camera, "offset", Vector2(7, -5), 0.04)
	tw.tween_property(camera, "offset", Vector2(-6, 5), 0.04)
	tw.tween_property(camera, "offset", Vector2.ZERO, 0.05)
