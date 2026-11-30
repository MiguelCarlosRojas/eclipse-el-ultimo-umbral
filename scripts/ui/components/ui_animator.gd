class_name UIAnimator
extends RefCounted

## Centralized animation, palette, and reduced-motion helper for ECLIPSE: El Último Umbral.

const COL_OBSIDIAN := Color("#0B0C12")
const COL_CHARCOAL := Color("#161822")
const COL_WINE := Color("#32131D")
const COL_CRIMSON := Color("#9C2233")
const COL_GOLD := Color("#C99C42")
const COL_IVORY := Color("#F2E9D8")


static func is_reduced_motion() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var sm := tree.root.get_node_or_null("SaveManager")
	if sm != null and sm.get("graphics_settings") is Dictionary:
		return bool(sm.graphics_settings.get("reduce_motion", false))
	return false


static func anim_duration(base_dur: float) -> float:
	return 0.01 if is_reduced_motion() else maxf(0.04, base_dur)


static func animate_panel_enter(ctrl: Control, from_offset: Vector2 = Vector2(0.0, 18.0), duration: float = 0.28, delay: float = 0.0) -> Tween:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var d := anim_duration(duration)
	if is_reduced_motion():
		ctrl.modulate.a = 1.0
		ctrl.scale = Vector2.ONE
		return null
	var has_non_origin_anchor := not is_zero_approx(ctrl.anchor_left) or not is_zero_approx(ctrl.anchor_top) or not is_zero_approx(ctrl.anchor_right) or not is_zero_approx(ctrl.anchor_bottom)
	var in_container := (from_offset == Vector2.ZERO) or (ctrl.get_parent() == null) or (ctrl.get_parent() is Container) or has_non_origin_anchor
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.modulate.a = 0.0
	ctrl.scale = Vector2(0.97, 0.97)
	var tw := ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 1.0, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not in_container:
		var base_pos := ctrl.position
		ctrl.position = base_pos + from_offset
		tw.tween_property(ctrl, "position", base_pos, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


static func animate_panel_exit(ctrl: Control, to_offset: Vector2 = Vector2(0.0, 12.0), duration: float = 0.18) -> Tween:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var d := anim_duration(duration)
	var in_container := ctrl.get_parent() is Container
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 0.0, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if not in_container:
		tw.tween_property(ctrl, "position", ctrl.position + to_offset, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "scale", Vector2(0.96, 0.96), d)
	return tw


static func stagger_children(container: Node, from_offset: Vector2 = Vector2(-14.0, 0.0), step_delay: float = 0.04, base_delay: float = 0.04) -> void:
	if container == null or is_reduced_motion():
		return
	var idx := 0
	for c in container.get_children():
		if c is Control and (c as Control).visible:
			animate_panel_enter(c as Control, from_offset, 0.24, base_delay + float(idx) * step_delay)
			idx += 1


static func animate_unlock_celebration(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or is_reduced_motion():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var orig := ctrl.modulate
	var tw := ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(ctrl, "scale", Vector2(1.07, 1.07), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ctrl, "modulate", Color(1.25, 1.15, 0.88, 1.0), 0.14)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ctrl, "modulate", orig, 0.22)


static func animate_number_pop(lbl: Label, flash_color: Color = COL_GOLD) -> void:
	if lbl == null or not is_instance_valid(lbl):
		return
	lbl.pivot_offset = lbl.size * 0.5
	if is_reduced_motion():
		return
	var tw := lbl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(lbl, "scale", Vector2(1.16, 1.16), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate", flash_color, 0.09)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate", Color.WHITE, 0.16)
