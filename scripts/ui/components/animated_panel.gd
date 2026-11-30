class_name AnimatedPanel
extends RefCounted

## Unified ECLIPSE obsidian panel styling + directional entrance/exit helper.


static func apply(panel: PanelContainer, border_color: Color = Color(0.55, 0.44, 0.24, 0.85), bg_color: Color = Color(0.055, 0.062, 0.095, 0.94)) -> void:
	if panel == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border_color
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 8
	panel.add_theme_stylebox_override("panel", sb)


static func reveal(ctrl: Control, from_offset: Vector2 = Vector2(0.0, 20.0), duration: float = 0.28, delay: float = 0.0) -> Tween:
	return UIAnimator.animate_panel_enter(ctrl, from_offset, duration, delay)


static func dismiss(ctrl: Control, to_offset: Vector2 = Vector2(0.0, 12.0), duration: float = 0.18) -> Tween:
	return UIAnimator.animate_panel_exit(ctrl, to_offset, duration)
