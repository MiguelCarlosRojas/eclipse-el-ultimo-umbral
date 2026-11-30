class_name MeleeSlashFX
extends Node2D

## Visual slash/slam/whip arc spawned dynamically by PlayerCombatController.

var _facing_right: bool = true
var _radius: float = 54.0
var _color: Color = Color("#F2E9D8")
var _pattern: String = "MELEE_ARC"
var _life: float = 0.22
var _max_life: float = 0.22


static func spawn(parent: Node, pos: Vector2, facing_right: bool, radius: float, tint: Color, pattern: String = "MELEE_ARC") -> void:
	if parent == null:
		return
	var fx := MeleeSlashFX.new()
	fx.global_position = pos
	fx._facing_right = facing_right
	fx._radius = clampf(radius, 36.0, 180.0)
	fx._color = tint
	fx._pattern = pattern
	parent.add_child(fx)


func _ready() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.18, 1.18), _max_life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, _max_life).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_life = maxf(0.0, _life - delta)
	queue_redraw()


func _draw() -> void:
	var dir := 1.0 if _facing_right else -1.0
	if _pattern == "MAGIC_NOVA":
		draw_arc(Vector2.ZERO, _radius * 0.72, 0.0, TAU, 36, _color, 5.0)
		draw_arc(Vector2.ZERO, _radius * 0.45, 0.0, TAU, 28, Color.WHITE, 2.5)
		return
	if _pattern == "MELEE_WHIP":
		draw_line(Vector2.ZERO, Vector2(dir * _radius, -8.0), _color, 5.0)
		draw_line(Vector2.ZERO, Vector2(dir * (_radius * 0.92), 6.0), Color.WHITE, 2.0)
		return
	var start_ang := -0.95 if _facing_right else (PI - 0.95)
	var end_ang := 0.95 if _facing_right else (PI + 0.95)
	draw_arc(Vector2(dir * 8.0, 0.0), _radius * 0.65, start_ang, end_ang, 18, _color, 6.0 if _pattern == "MELEE_SLAM" else 4.5)
	draw_arc(Vector2(dir * 12.0, 0.0), _radius * 0.58, start_ang * 0.85, end_ang * 0.85, 14, Color.WHITE, 2.0)
