class_name AnimatedButton
extends RefCounted

## Reusable ECLIPSE animated gothic button system:
## Obsidian/Wine/Bronze variants, luminous hover rim transition,
## subtle scale tween, press dip, persistent selected border, and discrete SFX.

enum VariantKind {
	PRIMARY,
	SECONDARY,
	DANGER,
	NAV,
	GHOST,
}

static var _last_hover_ms: int = 0


static func apply(btn: Button, variant: VariantKind = VariantKind.SECONDARY, icon_path: String = "", selected: bool = false) -> void:
	if btn == null:
		return

	var normal_bg := Color("#161822")
	normal_bg.a = 0.94
	var hover_bg := Color(0.14, 0.10, 0.16, 0.98)
	var border_norm := Color(0.55, 0.44, 0.24, 0.85)
	var border_hov := UIAnimator.COL_GOLD
	var fg := UIAnimator.COL_IVORY

	match variant:
		VariantKind.PRIMARY:
			normal_bg = Color(0.24, 0.09, 0.13, 0.96)
			hover_bg = Color(0.42, 0.12, 0.18, 0.99)
			border_norm = UIAnimator.COL_GOLD
			border_hov = Color(1.0, 0.88, 0.56, 1.0)
			fg = UIAnimator.COL_IVORY
		VariantKind.DANGER:
			normal_bg = Color(0.22, 0.07, 0.10, 0.95)
			hover_bg = Color(0.52, 0.11, 0.17, 0.98)
			border_norm = UIAnimator.COL_CRIMSON
			border_hov = Color(0.98, 0.42, 0.48, 1.0)
			fg = Color(1.0, 0.90, 0.88, 1.0)
		VariantKind.NAV:
			normal_bg = Color(0.08, 0.09, 0.14, 0.95)
			hover_bg = Color(0.15, 0.14, 0.22, 0.98)
			border_norm = Color(0.50, 0.40, 0.22, 0.82)
			border_hov = UIAnimator.COL_GOLD
		VariantKind.GHOST:
			normal_bg = Color(0.05, 0.055, 0.085, 0.72)
			hover_bg = Color(0.16, 0.11, 0.16, 0.92)
			border_norm = Color(0.42, 0.34, 0.20, 0.55)
			border_hov = UIAnimator.COL_GOLD

	btn.set_meta("eclipse_variant", int(variant))
	var n_box := _make_box(normal_bg, border_norm, 3 if selected else 2, selected)
	var h_box := _make_box(hover_bg, border_hov, 4 if variant == VariantKind.PRIMARY else 3, true)
	var p_box := _make_box(hover_bg.darkened(0.24), border_hov, 2, true)
	var d_box := _make_box(Color(0.06, 0.065, 0.09, 0.65), Color(0.24, 0.22, 0.26, 0.55), 1, false)

	btn.add_theme_stylebox_override("normal", n_box)
	btn.add_theme_stylebox_override("hover", h_box)
	btn.add_theme_stylebox_override("pressed", p_box)
	btn.add_theme_stylebox_override("focus", h_box)
	btn.add_theme_stylebox_override("disabled", d_box)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.82))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.82))
	btn.add_theme_color_override("font_disabled_color", Color(0.46, 0.44, 0.48, 0.75))

	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT

	btn.pivot_offset = btn.size * 0.5
	if not btn.has_meta("animated_btn_wired"):
		btn.set_meta("animated_btn_wired", true)
		btn.resized.connect(func() -> void:
			btn.pivot_offset = btn.size * 0.5
		)
		btn.mouse_entered.connect(func() -> void:
			if btn.disabled:
				return
			_play_discrete_hover()
			if not UIAnimator.is_reduced_motion():
				btn.pivot_offset = btn.size * 0.5
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "scale", Vector2(1.028, 1.028), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(btn, "modulate", Color(1.08, 1.05, 1.0, 1.0), 0.11)
		)
		btn.mouse_exited.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(btn, "modulate", Color.WHITE, 0.12)
		)
		btn.button_down.connect(func() -> void:
			if not btn.disabled and not UIAnimator.is_reduced_motion():
				btn.pivot_offset = btn.size * 0.5
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "scale", Vector2(0.97, 0.97), 0.06)
		)
		btn.button_up.connect(func() -> void:
			if not btn.disabled and not UIAnimator.is_reduced_motion():
				var target := Vector2(1.025, 1.025) if btn.is_hovered() else Vector2.ONE
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "scale", target, 0.09)
		)
		btn.focus_entered.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				btn.pivot_offset = btn.size * 0.5
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "modulate", Color(1.10, 1.06, 0.96, 1.0), 0.12)
		)
		btn.focus_exited.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(btn, "modulate", Color.WHITE, 0.12)
		)


static func set_selected(btn: Button, selected: bool) -> void:
	if btn == null:
		return
	var v_int := int(btn.get_meta("eclipse_variant", int(VariantKind.NAV)))
	apply(btn, v_int as VariantKind, "", selected)


static func _play_discrete_hover() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_hover_ms < 85:
		return
	_last_hover_ms = now
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var am := tree.root.get_node_or_null("AudioManager")
		if am != null and am.has_method("play_ui_hover"):
			am.play_ui_hover()


static func _make_box(bg: Color, border: Color, left_w: int, luminous: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = left_w + (2 if luminous else 0)
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.border_color = border
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.corner_radius_bottom_left = 6
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.82, 0.62, 0.25, 0.24) if luminous else Color(0, 0, 0, 0.50)
	sb.shadow_size = 5 if luminous else 3
	return sb
