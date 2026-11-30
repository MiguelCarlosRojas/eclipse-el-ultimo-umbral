class_name SummonedWispFX
extends Node2D

## Temporary spectral/drone minion orb spawned by `special_summon` attacks.
## Orbits briefly, telegraphs, then fires an aimed projectile before dissolving.

signal fire_requested(pos: Vector2, vel: Vector2, dmg: int, tint: Color, status_eff: String, traj: String)

var _color: Color = Color(0.65, 0.45, 0.98)
var _damage: int = 10
var _status_effect: String = ""
var _traj: String = "straight"
var _speed: float = 340.0
var _life: float = 1.65
var _fire_at: float = 0.72
var _fired_count: int = 0
var _max_shots: int = 2
var _orbit_phase: float = 0.0
var _anchor_offset: Vector2 = Vector2.ZERO


static func spawn(parent: Node, pos: Vector2, col: Color, dmg: int, status_eff: String, traj: String, spd: float, shots: int = 2, phase_off: float = 0.0) -> Node2D:
	if parent == null:
		return null
	var w := new()
	w.global_position = pos
	w._color = col
	w._damage = maxi(4, dmg)
	w._status_effect = status_eff
	w._traj = traj
	w._speed = spd
	w._max_shots = clampi(shots, 1, 3)
	w._orbit_phase = phase_off
	w._anchor_offset = pos
	parent.add_child(w)
	return w


func _process(delta: float) -> void:
	_life -= delta
	_orbit_phase += delta * 5.0
	position += Vector2(cos(_orbit_phase) * 18.0, sin(_orbit_phase * 1.4) * 22.0) * delta
	_fire_at -= delta
	if _fire_at <= 0.0 and _fired_count < _max_shots:
		_fired_count += 1
		_fire_at = 0.48
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		if pl != null:
			var dir := (pl.global_position - global_position).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.LEFT
			fire_requested.emit(global_position + dir * 16.0, dir * _speed, _damage, _color, _status_effect, _traj)
	queue_redraw()
	if _life <= 0.0:
		queue_free()


func _draw() -> void:
	var pulse := 1.0 + 0.18 * sin(_orbit_phase * 2.0)
	draw_circle(Vector2.ZERO, 12.0 * pulse, Color(_color.r, _color.g, _color.b, 0.35))
	draw_circle(Vector2.ZERO, 7.0 * pulse, _color)
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
