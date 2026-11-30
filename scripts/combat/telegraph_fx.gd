class_name TelegraphFX
extends Node2D

## Readable visual combat telegraph for enemy & boss attacks:
## draws aim lines, melee warning arcs, jump/drop reticles, or counter shields
## during spec.telegraph before execution.

var _kind: String = "aim_line" # aim_line | melee_arc | ring | counter | beam
var _color: Color = Color(1.0, 0.72, 0.25)
var _dir: Vector2 = Vector2.RIGHT
var _radius: float = 80.0
var _duration: float = 0.38
var _elapsed: float = 0.0


static func spawn(parent: Node, pos: Vector2, kind: String, col: Color, dir: Vector2, radius: float, duration: float) -> Node2D:
	if parent == null:
		return null
	var fx := new()
	fx.global_position = pos
	fx._kind = kind
	fx._color = col
	fx._dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	fx._radius = clampf(radius, 32.0, 420.0)
	fx._duration = maxf(0.18, duration)
	fx.z_index = 4
	parent.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var alpha := lerpf(0.28, 0.85, t)
	var col := Color(_color.r, _color.g, _color.b, alpha)
	match _kind:
		"aim_line":
			var end_pt := _dir * clampf(_radius, 90.0, 320.0)
			draw_dashed_line(Vector2.ZERO, end_pt, col, 2.5, 8.0)
			draw_circle(end_pt, 5.0 * (1.0 - t * 0.4), col)
		"melee_arc":
			var base_ang := _dir.angle()
			draw_arc(Vector2.ZERO, _radius * (0.65 + 0.35 * t), base_ang - 0.9, base_ang + 0.9, 16, col, 3.5)
		"counter":
			draw_arc(Vector2.ZERO, _radius * 0.65, 0.0, TAU, 24, Color(1.0, 0.9, 0.35, alpha), 3.0)
		"beam":
			var b_end := _dir * _radius
			draw_line(Vector2.ZERO, b_end, Color(col.r, col.g, col.b, alpha * 0.55), 14.0 * (1.0 - t * 0.5))
			draw_line(Vector2.ZERO, b_end, Color.WHITE, 2.0)
		_:
			draw_arc(Vector2.ZERO, _radius * lerpf(0.4, 1.0, t), 0.0, TAU, 24, col, 3.0)
