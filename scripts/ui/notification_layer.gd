extends CanvasLayer

## Animated toast notification overlay with priority queue and simultaneous stacking.

const MAX_VISIBLE := 2

@onready var anchor_root: MarginContainer = $AnchorRoot
@onready var stack_container: VBoxContainer = $AnchorRoot/Stack

var _queue: Array[Dictionary] = []
var _active_count: int = 0
var _toast_width: float = 308.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	NotificationManager.notification_requested.connect(_on_notification_requested)
	NotificationManager.clear_requested.connect(_on_clear_requested)
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	var left_pad := clampf(vp.x * 0.012, 12.0, 26.0)
	var top_pad := clampf(vp.y * 0.105, 68.0, 96.0)
	_toast_width = clampf(vp.x * 0.25, 240.0, 360.0)
	if is_instance_valid(anchor_root):
		anchor_root.anchor_left = 0.0
		anchor_root.anchor_top = 0.0
		anchor_root.anchor_right = 0.0
		anchor_root.anchor_bottom = 0.0
		anchor_root.offset_left = left_pad
		anchor_root.offset_top = top_pad
		anchor_root.offset_right = left_pad + _toast_width + 16.0
		anchor_root.offset_bottom = vp.y * 0.48
	for child in stack_container.get_children():
		if child is PanelContainer:
			(child as PanelContainer).custom_minimum_size.x = _toast_width


func _on_clear_requested() -> void:
	_queue.clear()
	_active_count = 0
	for c in stack_container.get_children():
		c.queue_free()


func _on_notification_requested(payload: Dictionary) -> void:
	if bool(payload.get("priority", false)):
		_queue.push_front(payload)
	else:
		_queue.push_back(payload)
	_pump_queue()


func _pump_queue() -> void:
	while _active_count < MAX_VISIBLE and not _queue.is_empty():
		var item: Dictionary = _queue.pop_front()
		_spawn_toast(item)


const CATEGORY_ICONS := {
	NotificationManager.Category.ACHIEVEMENT: "res://assets/icons/medieval/Materials/materials_022_coin.png",
	NotificationManager.Category.ITEM: "res://assets/icons/medieval/Chests/chest_006_gold_open.png",
	NotificationManager.Category.OUTFIT: "res://assets/icons/medieval/Armor/armor_009_armor_chest.png",
	NotificationManager.Category.SKILL: "res://assets/icons/medieval/Materials/materials_023_diamond.png",
	NotificationManager.Category.HEALTH: "res://assets/icons/medieval/Potions/potion_002_small_red.png",
	NotificationManager.Category.LEVEL_MAP: "res://assets/icons/medieval/Tools/tools_010_scroll_red.png",
	NotificationManager.Category.NARRATIVE: "res://assets/icons/medieval/Tools/tools_006_book_red.png",
	NotificationManager.Category.SECRET: "res://assets/icons/medieval/Tools/tools_005_key_gold.png",
}


func _spawn_toast(payload: Dictionary) -> void:
	_active_count += 1
	var accent: Color = payload.get("color", Color(0.28, 0.63, 1.0))

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(_toast_width, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.13, 0.94)
	style.border_width_left = 5
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = accent
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	style.content_margin_left = 12
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var cat_val := int(payload.get("category", NotificationManager.Category.NARRATIVE))
	var ip := str(CATEGORY_ICONS.get(cat_val, "res://assets/icons/medieval/Tools/tools_006_book_red.png"))
	if ResourceLoader.exists(ip):
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = load(ip)
		hbox.add_child(ic)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lbl_header := Label.new()
	lbl_header.text = str(payload.get("header", "NOTIFICACIÓN"))
	lbl_header.add_theme_font_size_override("font_size", 11)
	lbl_header.add_theme_color_override("font_color", accent)
	vbox.add_child(lbl_header)

	var lbl_title := Label.new()
	lbl_title.text = str(payload.get("title", ""))
	lbl_title.add_theme_font_size_override("font_size", 15)
	lbl_title.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	vbox.add_child(lbl_title)

	var lbl_msg := Label.new()
	lbl_msg.text = str(payload.get("message", ""))
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_msg.add_theme_font_size_override("font_size", 12)
	lbl_msg.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	vbox.add_child(lbl_msg)

	var dur := float(payload.get("duration", 3.2))
	var duration_bar := ProgressBar.new()
	duration_bar.custom_minimum_size = Vector2(0, 3)
	duration_bar.max_value = 100.0
	duration_bar.value = 100.0
	duration_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.05, 0.08, 0.85)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = accent
	duration_bar.add_theme_stylebox_override("background", bar_bg)
	duration_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(duration_bar)

	hbox.add_child(vbox)
	panel.add_child(hbox)
	stack_container.add_child(panel)

	var reduced := UIAnimator.is_reduced_motion()
	panel.modulate.a = 0.0
	if not reduced:
		panel.position.x = 70.0
	var enter_t := 0.05 if reduced else 0.24
	var exit_t := 0.05 if reduced else 0.28
	var tw := panel.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, enter_t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "position:x", 0.0, enter_t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(duration_bar, "value", 0.0, dur)
	tw.chain().tween_property(panel, "modulate:a", 0.0, exit_t)
	if not reduced:
		tw.parallel().tween_property(panel, "position:x", 54.0, exit_t)
	tw.tween_callback(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free()
		_active_count = maxi(0, _active_count - 1)
		_pump_queue()
	)
