class_name AnimatedCard
extends RefCounted

## Interactive dark-fantasy card with rarity/accent border, subtle hover elevation,
## selection highlight, and staggered entrance animation.


static func apply(card: PanelContainer, accent: Color = UIAnimator.COL_GOLD, highlighted: bool = false, stagger_idx: int = -1) -> void:
	if card == null:
		return
	var bg := Color(0.11, 0.09, 0.13, 0.96) if highlighted else Color(0.075, 0.082, 0.12, 0.95)
	var b_norm := accent if highlighted else accent.darkened(0.35)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 4 if highlighted else 3
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.border_color = b_norm
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.22 if highlighted else 0.08)
	sb.shadow_size = 5 if highlighted else 2
	card.add_theme_stylebox_override("panel", sb)

	card.pivot_offset = card.size * 0.5
	if not card.has_meta("animated_card_wired"):
		card.set_meta("animated_card_wired", true)
		card.resized.connect(func() -> void: card.pivot_offset = card.size * 0.5)
		card.mouse_entered.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				card.pivot_offset = card.size * 0.5
				var tw := card.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(card, "scale", Vector2(1.018, 1.018), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(card, "modulate", Color(1.08, 1.05, 1.0, 1.0), 0.11)
		)
		card.mouse_exited.connect(func() -> void:
			if not UIAnimator.is_reduced_motion():
				var tw := card.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(card, "scale", Vector2.ONE, 0.12)
				tw.parallel().tween_property(card, "modulate", Color.WHITE, 0.12)
		)

	if stagger_idx >= 0:
		UIAnimator.animate_panel_enter(card, Vector2.ZERO, 0.22, minf(0.45, float(stagger_idx) * 0.03))
