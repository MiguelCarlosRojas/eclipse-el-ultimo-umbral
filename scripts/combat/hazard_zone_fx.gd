class_name HazardZoneFX
extends Area2D

## Interactive telegraphing area zone / trap / environmental hazard spawned
## dynamically by procedural enemy and boss special attacks.

var _radius: float = 52.0
var _damage: int = 12
var _status_effect: String = ""
var _color: Color = Color(1.0, 0.35, 0.25)
var _arm_timer: float = 0.42
var _life_timer: float = 1.6
var _tick_timer: float = 0.0
var _armed: bool = false
var _ring_poly: Polygon2D = null


static func spawn(parent: Node, pos: Vector2, col: Color, radius: float = 54.0, dmg: int = 12, status_eff: String = "", arm_delay: float = 0.42, duration: float = 1.4) -> Area2D:
	if parent == null:
		return null
	var hz := new()
	hz.global_position = pos
	hz._color = col
	hz._radius = clampf(radius, 24.0, 160.0)
	hz._damage = maxi(4, dmg)
	hz._status_effect = status_eff
	hz._arm_timer = maxf(0.28, arm_delay)
	hz._life_timer = maxf(0.5, duration)
	parent.add_child(hz)
	return hz


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var shp := CircleShape2D.new()
	shp.radius = _radius
	cs.shape = shp
	add_child(cs)

	_ring_poly = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a := TAU * float(i) / 18.0
		pts.append(Vector2(cos(a), sin(a)) * _radius)
	_ring_poly.polygon = pts
	_ring_poly.color = Color(_color.r, _color.g, _color.b, 0.22)
	add_child(_ring_poly)


func _physics_process(delta: float) -> void:
	if not _armed:
		_arm_timer -= delta
		var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.025)
		_ring_poly.scale = Vector2(pulse, pulse)
		if _arm_timer <= 0.0:
			_armed = true
			_ring_poly.scale = Vector2.ONE
			_ring_poly.color = Color(_color.r, _color.g, _color.b, 0.58)
			_apply_zone_hit()
		return

	_life_timer -= delta
	_tick_timer += delta
	_ring_poly.color.a = clampf(_life_timer * 0.4, 0.08, 0.58)
	if _tick_timer >= 0.65:
		_tick_timer = 0.0
		_apply_zone_hit()
	if _life_timer <= 0.0:
		queue_free()


func _apply_zone_hit() -> void:
	for body in get_overlapping_bodies():
		if body != null and body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(_damage)
			if not _status_effect.is_empty() and body.has_method("apply_status_effect"):
				body.apply_status_effect(_status_effect)
