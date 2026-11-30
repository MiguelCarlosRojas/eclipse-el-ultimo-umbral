extends Node

## Orchestrates ECLIPSE scene transitions (AnimatedTransition overlay),
## active level launch & checkpoint restoration, and cutscene callbacks.

const SCENE_MENU := "res://scenes/ui/menu/main_menu.tscn"
const SCENE_MAPS := "res://scenes/ui/maps/map_selection.tscn"
const SCENE_INVENTORY := "res://scenes/ui/inventory/inventory_screen.tscn"
const SCENE_SKILLS := "res://scenes/ui/skills/skill_tree.tscn"
const SCENE_ACHIEVEMENTS := "res://scenes/ui/achievements/achievements_screen.tscn"
const SCENE_SETTINGS := "res://scenes/ui/settings/settings_screen.tscn"
const SCENE_ENDINGS := "res://scenes/ui/endings/endings_gallery.tscn"
const SCENE_CUTSCENE := "res://scenes/ui/cutscene/cutscene_player.tscn"
const SCENE_LEVEL := "res://scenes/maps/main/level_arena.tscn"

var active_level: DataModels.LevelData = null
var pending_cutscene_id: String = ""
var pending_cutscene_next_scene: String = ""
var pending_ending_result: Dictionary = {}
var pending_resume_checkpoint: bool = false
var settings_return_scene: String = SCENE_MENU
var navigation_stack: Array[String] = []

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transition_crest: TextureRect
var _transition_label: Label
var _notif_layer: CanvasLayer
var _transitioning: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_global_overlays()


func is_transitioning() -> bool:
	return _transitioning


func _build_global_overlays() -> void:
	var notif_scene := load("res://scenes/ui/notifications/notification_layer.tscn")
	if notif_scene != null:
		_notif_layer = notif_scene.instantiate()
		add_child(_notif_layer)

	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 120
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.03, 0.035, 0.055, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_transition_crest = TextureRect.new()
	_transition_crest.custom_minimum_size = Vector2(72, 72)
	_transition_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_transition_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_transition_crest.modulate.a = 0.0
	if ResourceLoader.exists("res://assets/images/ui/app_icon.png"):
		_transition_crest.texture = load("res://assets/images/ui/app_icon.png")
	vb.add_child(_transition_crest)

	_transition_label = Label.new()
	_transition_label.text = ""
	_transition_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_transition_label.add_theme_font_size_override("font_size", 14)
	_transition_label.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	_transition_label.modulate.a = 0.0
	vb.add_child(_transition_label)

	center.add_child(vb)
	_fade_layer.add_child(center)
	add_child(_fade_layer)


func change_scene(scene_path: String, fade_duration: float = 0.24, caption: String = "") -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().paused = false
	var dur := 0.02 if UIAnimator.is_reduced_motion() else fade_duration
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_label.text = caption
	var show_crest := not caption.is_empty() and not UIAnimator.is_reduced_motion()

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(_fade_rect, "color:a", 1.0, dur * 0.5)
	if show_crest:
		tw.tween_property(_transition_crest, "modulate:a", 0.92, dur * 0.45)
		tw.tween_property(_transition_label, "modulate:a", 0.95, dur * 0.45)
	tw.chain().tween_callback(func() -> void:
		get_tree().change_scene_to_file(scene_path)
	)
	tw.tween_interval(0.05 if not show_crest else 0.14)
	tw.chain().set_parallel(true)
	tw.tween_property(_fade_rect, "color:a", 0.0, dur * 0.5)
	tw.tween_property(_transition_crest, "modulate:a", 0.0, dur * 0.4)
	tw.tween_property(_transition_label, "modulate:a", 0.0, dur * 0.4)
	tw.chain().tween_callback(func() -> void:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transitioning = false
	)


func clear_nav_context() -> void:
	navigation_stack.clear()


func return_to_previous_or_menu(fallback_scene: String = SCENE_MENU) -> void:
	var target := fallback_scene
	if not navigation_stack.is_empty():
		target = navigation_stack.pop_back()
	if target.is_empty():
		target = SCENE_MENU
	change_scene(target)


func start_level(level_data: DataModels.LevelData, use_checkpoint: bool = false) -> void:
	if level_data == null:
		return
	pending_resume_checkpoint = use_checkpoint
	active_level = level_data
	ProgressionManager.current_level_id = level_data.id
	var m_data: DataModels.MapData = ProgressionManager.maps_by_id.get(level_data.map_id, null)
	var caption := m_data.name if m_data != null else level_data.name
	change_scene(SCENE_LEVEL, 0.34, caption)


func continue_campaign(slot_id: String = "") -> void:
	if not SaveManager.load_game(slot_id):
		return
	var cp: Dictionary = ProgressionManager.checkpoint_state
	if bool(cp.get("in_active_level", false)):
		var lid := str(cp.get("level_id", ProgressionManager.current_level_id))
		var lvl: DataModels.LevelData = ProgressionManager.levels_by_id.get(lid, null)
		if lvl != null:
			start_level(lvl, true)
			return
	var resume_lvl := ProgressionManager.get_resume_level()
	start_level(resume_lvl, false)


func play_cutscene(cutscene_id: String, next_scene: String = SCENE_MENU, ending_payload: Dictionary = {}) -> void:
	pending_cutscene_id = cutscene_id
	pending_cutscene_next_scene = next_scene
	pending_ending_result = ending_payload.duplicate()
	change_scene(SCENE_CUTSCENE, 0.32, "Crónica del Umbral")


func return_to_menu() -> void:
	SaveManager.save_game()
	NotificationManager.clear_all()
	change_scene(SCENE_MENU, 0.26)


func show_secret_map_discovery_cinematic(m: DataModels.MapData) -> void:
	if m == null or DisplayServer.get_name() == "headless":
		return
	var layer := CanvasLayer.new()
	layer.layer = 135
	var root_ctl := Control.new()
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root_ctl)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.02, 0.05, 0.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(center)

	var panel := PanelContainer.new()
	ResponsiveLayout.fit_modal(panel, self, 680.0, 210.0, 0.88, 0.40)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	AnimatedPanel.apply(panel, Color(0.95, 0.30, 0.52, 0.95), Color(0.06, 0.04, 0.09, 0.96))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if ResourceLoader.exists(m.background):
		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(210, 140)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.texture = load(m.background)
		hbox.add_child(thumb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)

	var tag := Label.new()
	tag.text = "REINO OCULTO REVELADO"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color(0.96, 0.38, 0.56))
	vb.add_child(tag)

	var title := Label.new()
	title.text = m.name.to_upper()
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "%s\n%s" % [m.theme, m.description]
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UIAnimator.COL_IVORY)
	vb.add_child(sub)

	hbox.add_child(vb)
	panel.add_child(hbox)
	center.add_child(panel)
	add_child(layer)

	var reduced := UIAnimator.is_reduced_motion()
	panel.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if not reduced:
		tw.parallel().tween_property(backdrop, "color:a", 0.58, 0.35)
		tw.parallel().tween_property(panel, "modulate:a", 1.0, 0.42)
		tw.tween_interval(2.4)
		tw.tween_property(backdrop, "color:a", 0.0, 0.45)
		tw.parallel().tween_property(panel, "modulate:a", 0.0, 0.45)
	else:
		backdrop.color.a = 0.45
		panel.modulate.a = 1.0
		tw.tween_interval(1.2)
		tw.tween_property(panel, "modulate:a", 0.0, 0.15)
	tw.tween_callback(layer.queue_free)
