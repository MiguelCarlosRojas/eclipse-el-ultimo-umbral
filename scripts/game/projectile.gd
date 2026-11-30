extends Area2D

## Ranged combat projectile for player, enemies, and bosses.
## Executes straight, diagonal, parabolic_arc, curved_bezier, sinusoidal_wave,
## spiral, wall_ricochet, limited_homing, radial_ring, and compound_split trajectories.

var velocity: Vector2 = Vector2(560.0, 0.0)
var damage: int = 20
var player_owned: bool = true
var is_crit: bool = false
var stun_duration: float = 0.0
var status_effect: String = ""
var lifesteal: int = 0
var breaks_shield: bool = false
var lifetime: float = 2.6
var trajectory_mode: String = "straight"
var bounces_left: int = 0
var homing_strength: float = 0.0
var wave_amplitude: float = 0.0
var wave_freq: float = 10.0
var gravity_y: float = 0.0
var age: float = 0.0
var _split_done: bool = false
var _curve_sign: float = 1.0
var _area_scale: float = 1.0
var _last_tint: Color = Color(1.0, 0.25, 0.30)
var pool_owner: RefCounted = null

@onready var rect_visual: ColorRect = $VisualRect
@onready var core_visual: ColorRect = $VisualRect/CoreRect


func reset_for_pool() -> void:
	lifetime = 2.6
	age = 0.0
	trajectory_mode = "straight"
	bounces_left = 0
	homing_strength = 0.0
	wave_amplitude = 0.0
	wave_freq = 10.0
	gravity_y = 0.0
	status_effect = ""
	lifesteal = 0
	breaks_shield = false
	is_crit = false
	stun_duration = 0.0
	_split_done = false
	_curve_sign = 1.0
	_area_scale = 1.0
	scale = Vector2.ONE


func setup(
	pos: Vector2, vel: Vector2, dmg: int, from_player: bool,
	tint: Color = Color(1.0, 0.85, 0.2), crit: bool = false, stun: float = 0.0,
	p_status: String = "", p_lifesteal: int = 0, p_breaks_shield: bool = false,
	traj: String = "straight", bounces: int = 0, homing: float = 0.0, grav: float = 0.0, area_mult: float = 1.0
) -> void:
	reset_for_pool()
	global_position = pos
	velocity = vel
	damage = dmg
	player_owned = from_player
	is_crit = crit
	stun_duration = stun
	status_effect = p_status
	lifesteal = p_lifesteal
	breaks_shield = p_breaks_shield
	trajectory_mode = traj
	bounces_left = bounces
	homing_strength = homing
	gravity_y = grav
	_area_scale = clampf(area_mult, 0.75, 1.6)
	_last_tint = tint
	_curve_sign = -1.0 if (int(absf(pos.x + pos.y)) % 2 == 0) else 1.0

	if trajectory_mode == "sinusoidal_wave":
		wave_amplitude = 145.0
	elif trajectory_mode == "spiral":
		wave_amplitude = 190.0
		wave_freq = 14.0
	elif trajectory_mode == "curved_bezier":
		wave_amplitude = 130.0
		wave_freq = 4.2
	elif trajectory_mode == "parabolic_arc" and gravity_y == 0.0:
		gravity_y = 540.0
	elif trajectory_mode == "diagonal" and absf(velocity.y) < 35.0:
		velocity = velocity.rotated(0.22 * _curve_sign)

	scale = Vector2(_area_scale, _area_scale)
	if from_player:
		collision_layer = 8 # Layer 4
		collision_mask = 1 | 4 # World + Enemies/Bosses
	else:
		collision_layer = 16 # Layer 5
		collision_mask = 1 | 2 # World + Player

	if is_inside_tree():
		_apply_visuals(tint)
	else:
		ready.connect(func() -> void: _apply_visuals(tint), CONNECT_ONE_SHOT)


func _apply_visuals(tint: Color) -> void:
	if player_owned:
		rect_visual.color = Color(1.0, 0.35, 0.95) if is_crit else tint
		core_visual.color = Color.WHITE
	else:
		# Respect procedural element tint on enemy & boss projectiles!
		rect_visual.color = tint
		core_visual.color = tint.lightened(0.62)
	rotation = velocity.angle()


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _despawn() -> void:
	if pool_owner != null and pool_owner.has_method("recycle"):
		pool_owner.recycle(self)
	else:
		queue_free()


func _physics_process(delta: float) -> void:
	age += delta
	if gravity_y != 0.0:
		velocity.y += gravity_y * delta
	if trajectory_mode == "limited_homing" and homing_strength > 0.0 and not player_owned:
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		if pl != null:
			var desired := (pl.global_position - global_position).normalized() * velocity.length()
			velocity = velocity.lerp(desired, clampf(homing_strength * delta, 0.0, 0.14))
	elif trajectory_mode == "curved_bezier":
		velocity = velocity.rotated(_curve_sign * 0.95 * delta)
	elif trajectory_mode in ["sinusoidal_wave", "spiral"]:
		var perp := Vector2(-velocity.y, velocity.x).normalized()
		position += perp * sin(age * wave_freq) * wave_amplitude * delta
	elif trajectory_mode == "compound_split" and not _split_done and age >= 0.42:
		_split_done = true
		_spawn_split_shards()

	position += velocity * delta
	rotation = velocity.angle()
	lifetime -= delta
	if lifetime <= 0.0:
		_despawn()


func _spawn_split_shards() -> void:
	if pool_owner == null or not pool_owner.has_method("acquire"):
		return
	for s in [-0.36, 0.36]:
		var shard := pool_owner.acquire() as Area2D
		if shard != null:
			shard.setup(
				global_position, velocity.rotated(s) * 0.92, maxi(4, int(round(float(damage) * 0.65))),
				player_owned, _last_tint.lightened(0.18), false, 0.0, status_effect, 0, false,
				"straight", 0, 0.0, 0.0, _area_scale * 0.78
			)


func _on_body_entered(body: Node2D) -> void:
	if not visible:
		return
	if body.is_in_group("world"):
		if bounces_left > 0:
			bounces_left -= 1
			if absf(velocity.x) > absf(velocity.y) * 1.4:
				velocity.x = -velocity.x
			else:
				velocity.y = -velocity.y
			rotation = velocity.angle()
			return
		_despawn()
		return
	if player_owned and body.has_method("take_damage") and not body.is_in_group("player"):
		var kb := signf(velocity.x) * (240.0 if is_crit else 145.0)
		if breaks_shield and body.has_method("break_shield"):
			body.break_shield()
		if not status_effect.is_empty() and body.has_method("apply_status_effect"):
			body.apply_status_effect(status_effect)
		body.take_damage(damage, stun_duration, is_crit, kb)
		if lifesteal > 0:
			var pl := get_tree().get_first_node_in_group("player")
			if pl != null and pl.has_method("heal"):
				pl.heal(lifesteal)
		var dmg_col := Color(0.98, 0.82, 0.30) if is_crit else Color(0.95, 0.91, 0.84)
		var dmg_txt := "¡CRÍT %d!" % damage if is_crit else "%d" % damage
		FloatingText.spawn(get_parent(), global_position, dmg_txt, dmg_col, is_crit)
		_spawn_hit_vfx(global_position)
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.play_sfx("res://assets/audio/sound_effects/hit.wav")
		_despawn()
	elif not player_owned and body.is_in_group("player") and body.has_method("take_damage"):
		if not status_effect.is_empty() and body.has_method("apply_status_effect"):
			body.apply_status_effect(status_effect)
		body.take_damage(damage)
		_spawn_hit_vfx(global_position)
		_despawn()


func _spawn_hit_vfx(pos: Vector2) -> void:
	var parent := get_parent()
	if parent == null or not ResourceLoader.exists("res://assets/images/effects/hit_burst_sheet.png"):
		return
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/images/effects/hit_burst_sheet.png")
	spr.hframes = 4
	spr.frame = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.global_position = pos
	spr.scale = Vector2(0.85, 0.85)
	parent.add_child(spr)
	var tw := spr.create_tween()
	tw.tween_property(spr, "frame", 3, 0.16)
	tw.tween_callback(spr.queue_free)
