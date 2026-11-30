class_name AnimatedPopup
extends RefCounted

## Reusable modal popup open/close animation controller for overlays & dialogs.


static func open(overlay: Control, panel: Control = null) -> void:
	if overlay == null:
		return
	overlay.visible = true
	overlay.modulate.a = 0.0
	var dur := UIAnimator.anim_duration(0.20)
	var tw := overlay.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(overlay, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if panel != null:
		UIAnimator.animate_panel_enter(panel, Vector2(0.0, 18.0), 0.24)


static func close(overlay: Control, panel: Control = null) -> void:
	if overlay == null or not overlay.visible:
		return
	if UIAnimator.is_reduced_motion():
		overlay.visible = false
		return
	var dur := UIAnimator.anim_duration(0.16)
	if panel != null:
		UIAnimator.animate_panel_exit(panel, Vector2(0.0, 12.0), dur)
	var tw := overlay.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(overlay, "modulate:a", 0.0, dur)
	tw.tween_callback(func() -> void:
		if is_instance_valid(overlay):
			overlay.visible = false
			overlay.modulate.a = 1.0
			if panel != null and is_instance_valid(panel):
				panel.modulate.a = 1.0
				panel.scale = Vector2.ONE
	)
