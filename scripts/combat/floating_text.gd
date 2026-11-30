class_name FloatingText
extends Node2D

## Floating combat damage/heal/discovery label popup spawned inside level_arena.

static func spawn(parent: Node, world_pos: Vector2, text_val: String, color: Color = Color(0.95, 0.91, 0.84), is_big: bool = false) -> void:
	if parent == null:
		return
	var lbl := Label.new()
	lbl.text = text_val
	lbl.z_index = 40
	lbl.global_position = world_pos + Vector2(-24.0, -36.0)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_font_size_override("font_size", 18 if is_big else 14)
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - (42.0 if is_big else 28.0), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)
