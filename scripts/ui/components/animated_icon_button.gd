class_name AnimatedIconButton
extends RefCounted

## Compact rounded obsidian-gold icon button (Pause, Diary triggers, quick icons)
## with luminous border hover, scale pulse, and accessibility support.


static func apply(btn: Button, icon_path: String = "", tooltip: String = "", accent: Color = UIAnimator.COL_GOLD) -> void:
	if btn == null:
		return
	var n_box := _make_circle_box(Color(0.065, 0.072, 0.115, 0.92), accent.darkened(0.25), false)
	var h_box := _make_circle_box(Color(0.18, 0.095, 0.14, 0.97), accent, true)
	var p_box := _make_circle_box(Color(0.10, 0.055, 0.085, 0.99), accent, true)
	btn.add_theme_stylebox_override("normal", n_box)
	btn.add_theme_stylebox_override("hover", h_box)
	btn.add_theme_stylebox_override("pressed", p_box)
	btn.add_theme_stylebox_override("focus", h_box)

	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_color_override("icon_normal_color", Color(0.95, 0.88, 0.68, 1))
		btn.add_theme_color_override("icon_hover_color", Color(1.0, 0.95, 0.78, 1))
		btn.add_theme_color_override("icon_pressed_color", accent)
	if not tooltip.is_empty():
		btn.tooltip_text = tooltip

	btn.pivot_offset = btn.size * 0.5
	if not btn.has_meta("animated_icon_wired"):
		btn.set_meta("animated_icon_wired", true)
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
		btn.mouse_entered.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				btn.pivot_offset = btn.size * 0.5
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "scale", Vector2.ONE, 0.11)
		)


static func _make_circle_box(bg: Color, border: Color, glow: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(border.r, border.g, border.b, 0.32 if glow else 0.42)
	sb.shadow_size = 6 if glow else 3
	return sb
