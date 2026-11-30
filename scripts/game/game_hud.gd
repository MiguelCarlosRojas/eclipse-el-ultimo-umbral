extends CanvasLayer

## Spatially distributed ECLIPSE HUD:
## - Top-Left: Pixel-art Hearts + Invulnerability badge
## - Bottom-Left: Ornamental AnimatedProgressBar Health + Equipped Weapon badge
## - Top-Right: Compact AnimatedIconButton Pause trigger
## - Mid-Right: Independent Score counter + Special Energy charge bar
## - Bottom-Right: Compact Mission Timer capsule
## - Center-Top (temporary): Cinematic chapter intro banner fading out after ~3.2s

signal retry_requested
signal next_level_requested
signal save_requested
signal decision_made(decision_id: String, option: int)

const ROMAN := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV"]

# Zone 1: Top-Left Lives
@onready var top_left_lives: Control = $TopLeftLives
@onready var lives_panel: PanelContainer = $TopLeftLives/LivesPanel
@onready var hearts_box: HBoxContainer = $TopLeftLives/LivesPanel/HBox/HeartsBox
@onready var invuln_badge: Label = $TopLeftLives/LivesPanel/HBox/InvulnBadge

# Zone 2: Bottom-Left Ornamental Health + Weapon Medallion
@onready var bottom_left_health: Control = $BottomLeftHealth
@onready var health_panel: PanelContainer = $BottomLeftHealth/HealthPanel
@onready var weapon_icon: TextureRect = $BottomLeftHealth/HealthPanel/HBox/WeaponIcon
@onready var bar_mount: Control = $BottomLeftHealth/HealthPanel/HBox/BarsVBox/BarMount
@onready var hp_label: Label = $BottomLeftHealth/HealthPanel/HBox/BarsVBox/InfoRow/HPLabel
@onready var weapon_state_label: Label = $BottomLeftHealth/HealthPanel/HBox/BarsVBox/InfoRow/WeaponStateLabel

# Zone 3: Top-Right Compact Pause
@onready var top_right_pause: Control = $TopRightPause
@onready var btn_pause: Button = $TopRightPause/BtnPause

# Zone 4: Mid-Right Score & Special Energy
@onready var mid_right_hud: Control = $MidRightHud
@onready var score_panel: PanelContainer = $MidRightHud/VBox/ScorePanel
@onready var score_label: Label = $MidRightHud/VBox/ScorePanel/VBox/ScoreLabel
@onready var score_delta_label: Label = $MidRightHud/VBox/ScorePanel/VBox/ScoreDeltaLabel
@onready var special_panel: PanelContainer = $MidRightHud/VBox/SpecialPanel
@onready var special_title: Label = $MidRightHud/VBox/SpecialPanel/VBox/SpecialTitle
@onready var special_bar: ProgressBar = $MidRightHud/VBox/SpecialPanel/VBox/SpecialBar
@onready var special_label: Label = $MidRightHud/VBox/SpecialPanel/VBox/SpecialLabel

# Zone 5: Bottom-Right Compact Timer
@onready var bottom_right_timer: Control = $BottomRightTimer
@onready var timer_panel: PanelContainer = $BottomRightTimer/TimerPanel
@onready var time_label: Label = $BottomRightTimer/TimerPanel/HBox/TimeLabel

# Temporary Cinematic Chapter Intro + Controls strip + Boss bar
@onready var chapter_intro: Control = $ChapterIntroBanner
@onready var chapter_intro_panel: PanelContainer = $ChapterIntroBanner/Panel
@onready var chapter_lbl: Label = $ChapterIntroBanner/Panel/VBox/ChapterLabel
@onready var world_lbl: Label = $ChapterIntroBanner/Panel/VBox/WorldLabel
@onready var mission_lbl: Label = $ChapterIntroBanner/Panel/VBox/MissionLabel
@onready var controls_hint: Control = $ControlsHint
@onready var controls_hint_lbl: Label = $ControlsHint/Label

@onready var boss_bar_margin: MarginContainer = $BossBarMargin
@onready var boss_bar_panel: PanelContainer = $BossBarMargin/BossPanel
@onready var boss_title_label: Label = $BossBarMargin/BossPanel/VBox/BossTitle
@onready var boss_hp_bar: ProgressBar = $BossBarMargin/BossPanel/VBox/BossHPBar
@onready var boss_phase_label: Label = $BossBarMargin/BossPanel/VBox/BossPhaseLabel

# Overlays
@onready var pause_overlay: Control = $PauseOverlay
@onready var pause_panel: PanelContainer = $PauseOverlay/Center/Panel
@onready var btn_pause_inv: Button = $PauseOverlay/Center/Panel/VBox/BtnInventory
@onready var btn_pause_skills: Button = $PauseOverlay/Center/Panel/VBox/BtnSkills

@onready var victory_overlay: Control = $VictoryOverlay
@onready var victory_panel: PanelContainer = $VictoryOverlay/Center/Panel
@onready var victory_title: Label = $VictoryOverlay/Center/Panel/VBox/TitleLabel
@onready var victory_stats: Label = $VictoryOverlay/Center/Panel/VBox/StatsLabel
@onready var btn_next_level: Button = $VictoryOverlay/Center/Panel/VBox/BtnRow/BtnNextLevel
@onready var btn_victory_atlas: Button = $VictoryOverlay/Center/Panel/VBox/BtnRow/BtnAtlas

@onready var gameover_overlay: Control = $GameOverOverlay
@onready var gameover_panel: PanelContainer = $GameOverOverlay/Center/Panel
@onready var gameover_stats: Label = $GameOverOverlay/Center/Panel/VBox/StatsLabel
@onready var btn_retry: Button = $GameOverOverlay/Center/Panel/VBox/BtnRow/BtnRetry
@onready var btn_load_save: Button = $GameOverOverlay/Center/Panel/VBox/BtnRow/BtnLoadSave
@onready var btn_go_menu: Button = $GameOverOverlay/Center/Panel/VBox/BtnRow/BtnMenu
@onready var btn_go_exit: Button = $GameOverOverlay/Center/Panel/VBox/BtnRow/BtnExit

@onready var note_overlay: Control = $NoteOverlay
@onready var note_panel: PanelContainer = $NoteOverlay/Center/Panel
@onready var note_title: Label = $NoteOverlay/Center/Panel/VBox/TitleLabel
@onready var note_meta: Label = $NoteOverlay/Center/Panel/VBox/MetaLabel
@onready var note_content: Label = $NoteOverlay/Center/Panel/VBox/ContentLabel
@onready var btn_close_note: Button = $NoteOverlay/Center/Panel/VBox/BtnCloseNote

@onready var decision_overlay: Control = $DecisionOverlay
@onready var decision_panel: PanelContainer = $DecisionOverlay/Center/Panel
@onready var dec_context: Label = $DecisionOverlay/Center/Panel/VBox/ContextLabel
@onready var dec_prompt: Label = $DecisionOverlay/Center/Panel/VBox/PromptLabel
@onready var btn_opt_a: Button = $DecisionOverlay/Center/Panel/VBox/BtnOptionA
@onready var btn_opt_b: Button = $DecisionOverlay/Center/Panel/VBox/BtnOptionB

var health_bar: AnimatedProgressBar
var _active_decision_id: String = ""
var _tex_heart_full: Texture2D
var _tex_heart_empty: Texture2D
var _prev_lives: int = -1
var _prev_score: int = 0
var _special_was_ready: bool = true
var _intro_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_overlay.visible = false
	victory_overlay.visible = false
	gameover_overlay.visible = false
	note_overlay.visible = false
	decision_overlay.visible = false
	boss_bar_panel.visible = false

	health_bar = AnimatedProgressBar.new()
	health_bar.accent_color = UIAnimator.COL_CRIMSON
	health_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_mount.add_child(health_bar)

	if ResourceLoader.exists("res://assets/images/ui/heart_full.png"):
		_tex_heart_full = load("res://assets/images/ui/heart_full.png")
	if ResourceLoader.exists("res://assets/images/ui/heart_empty.png"):
		_tex_heart_empty = load("res://assets/images/ui/heart_empty.png")

	_wire_buttons()
	_apply_hud_styles()
	_refresh_weapon_icon()
	_refresh_pause_unlocks()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)

	UIAnimator.animate_panel_enter(top_left_lives, Vector2(-14.0, -10.0), 0.25)
	UIAnimator.animate_panel_enter(bottom_left_health, Vector2(-14.0, 14.0), 0.28)
	UIAnimator.animate_panel_enter(top_right_pause, Vector2(14.0, -10.0), 0.25)
	UIAnimator.animate_panel_enter(mid_right_hud, Vector2(16.0, 0.0), 0.28)
	UIAnimator.animate_panel_enter(bottom_right_timer, Vector2(14.0, 14.0), 0.25)


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	var w: float = vp.x
	var h: float = vp.y
	var edge := clampf(w * 0.012, 12.0, 26.0)
	var edge_y := clampf(h * 0.016, 12.0, 24.0)

	if is_instance_valid(top_left_lives):
		top_left_lives.offset_left = edge
		top_left_lives.offset_top = edge_y
		top_left_lives.offset_right = edge + 216.0
		top_left_lives.offset_bottom = edge_y + 52.0

	var pause_w := clampf(w * 0.085, 96.0, 124.0)
	if is_instance_valid(top_right_pause):
		top_right_pause.offset_left = -(edge + pause_w)
		top_right_pause.offset_right = -edge
		top_right_pause.offset_top = edge_y
		top_right_pause.offset_bottom = edge_y + 42.0
		if is_instance_valid(btn_pause):
			btn_pause.custom_minimum_size = Vector2(pause_w, 38.0)

	var health_w := clampf(w * 0.25, 250.0, 360.0)
	if is_instance_valid(bottom_left_health):
		bottom_left_health.offset_left = edge
		bottom_left_health.offset_right = edge + health_w
		bottom_left_health.offset_top = -(edge_y + 70.0)
		bottom_left_health.offset_bottom = -edge_y
		if is_instance_valid(bar_mount):
			bar_mount.custom_minimum_size = Vector2(health_w - 92.0, 20.0)

	var right_hud_w := clampf(w * 0.13, 148.0, 200.0)
	if is_instance_valid(mid_right_hud):
		mid_right_hud.offset_left = -(edge + right_hud_w)
		mid_right_hud.offset_right = -edge
	if is_instance_valid(bottom_right_timer):
		bottom_right_timer.offset_left = -(edge + right_hud_w)
		bottom_right_timer.offset_right = -edge
		bottom_right_timer.offset_bottom = -edge_y
		bottom_right_timer.offset_top = -(edge_y + 48.0)

	# Keep top center banners safely between TopLeftLives & TopRightPause on any aspect
	var banner_side_margin := int(maxf(w * 0.21, edge + 240.0))
	banner_side_margin = maxi(banner_side_margin, int((w - 760.0) * 0.5))
	for mc in [chapter_intro, boss_bar_margin]:
		if is_instance_valid(mc):
			mc.add_theme_constant_override("margin_left", banner_side_margin)
			mc.add_theme_constant_override("margin_right", banner_side_margin)

	# Fit ControlsHint strictly between BottomLeftHealth and BottomRightTimer
	if is_instance_valid(controls_hint):
		var free_w := w - (edge * 2.0 + health_w + right_hud_w + 32.0)
		var hint_half := clampf(free_w * 0.48, 160.0, 310.0)
		controls_hint.offset_left = -hint_half
		controls_hint.offset_right = hint_half
		controls_hint.offset_bottom = -edge_y
		controls_hint.offset_top = -(edge_y + 34.0)
		if is_instance_valid(controls_hint_lbl):
			controls_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			controls_hint_lbl.visible = free_w >= 260.0

	ResponsiveLayout.fit_modal(pause_panel, self, 400.0, 0.0, 0.86)
	ResponsiveLayout.fit_modal(victory_panel, self, 540.0, 0.0, 0.88)
	ResponsiveLayout.fit_modal(gameover_panel, self, 560.0, 0.0, 0.90)
	ResponsiveLayout.fit_modal(note_panel, self, 580.0, 0.0, 0.90)
	ResponsiveLayout.fit_modal(decision_panel, self, 640.0, 0.0, 0.90)


func _wire_buttons() -> void:
	btn_pause.pressed.connect(toggle_pause)
	$PauseOverlay/Center/Panel/VBox/BtnResume.pressed.connect(toggle_pause)
	$PauseOverlay/Center/Panel/VBox/BtnSaveNow.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		save_requested.emit()
	)
	$PauseOverlay/Center/Panel/VBox/BtnRestart.pressed.connect(func() -> void:
		get_tree().paused = false
		retry_requested.emit()
	)
	btn_pause_inv.pressed.connect(func() -> void:
		save_requested.emit()
		_open_contextual_overlay(GameManager.SCENE_INVENTORY, true)
	)
	btn_pause_skills.pressed.connect(func() -> void:
		save_requested.emit()
		_open_contextual_overlay(GameManager.SCENE_SKILLS, true)
	)
	$PauseOverlay/Center/Panel/VBox/BtnSettings.pressed.connect(func() -> void:
		save_requested.emit()
		_open_contextual_overlay(GameManager.SCENE_SETTINGS, true)
	)
	$PauseOverlay/Center/Panel/VBox/BtnMenu.pressed.connect(func() -> void:
		get_tree().paused = false
		save_requested.emit()
		GameManager.clear_nav_context()
		GameManager.change_scene(GameManager.SCENE_MENU)
	)
	$PauseOverlay/Center/Panel/VBox/BtnExit.pressed.connect(func() -> void:
		save_requested.emit()
		get_tree().paused = false
		get_tree().quit()
	)

	btn_next_level.pressed.connect(func() -> void:
		get_tree().paused = false
		next_level_requested.emit()
	)
	btn_victory_atlas.pressed.connect(func() -> void:
		get_tree().paused = false
		GameManager.change_scene(GameManager.SCENE_MAPS)
	)

	btn_retry.pressed.connect(func() -> void:
		get_tree().paused = false
		retry_requested.emit()
	)
	btn_load_save.pressed.connect(func() -> void:
		get_tree().paused = false
		GameManager.continue_campaign(SaveManager.current_profile_id)
	)
	btn_go_menu.pressed.connect(func() -> void:
		get_tree().paused = false
		GameManager.change_scene(GameManager.SCENE_MENU)
	)
	btn_go_exit.pressed.connect(func() -> void:
		get_tree().quit()
	)

	btn_close_note.pressed.connect(func() -> void:
		AnimatedPopup.close(note_overlay, note_panel)
		get_tree().paused = false
	)
	btn_opt_a.pressed.connect(func() -> void: _pick_decision(1))
	btn_opt_b.pressed.connect(func() -> void: _pick_decision(2))
	ProgressionManager.inventory_changed.connect(_refresh_weapon_icon)
	if has_node("/root/UnlockManager"):
		get_node("/root/UnlockManager").unlocks_changed.connect(_refresh_pause_unlocks)


func _apply_hud_styles() -> void:
	for p in [lives_panel, health_panel, score_panel, special_panel, timer_panel]:
		AnimatedPanel.apply(p, Color(0.55, 0.44, 0.24, 0.78), Color(0.043, 0.047, 0.075, 0.84))
	AnimatedPanel.apply(chapter_intro_panel, UIAnimator.COL_GOLD, Color(0.045, 0.05, 0.085, 0.90))
	for mp in [pause_panel, victory_panel, gameover_panel, note_panel, decision_panel, boss_bar_panel]:
		AnimatedPanel.apply(mp)

	AnimatedButton.apply(btn_pause, AnimatedButton.VariantKind.NAV, "res://assets/ui/gui_pack/icon/settings_regular.png")
	btn_pause.text = "PAUSA"
	AnimatedButton.apply($PauseOverlay/Center/Panel/VBox/BtnResume, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply($PauseOverlay/Center/Panel/VBox/BtnSaveNow, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply($PauseOverlay/Center/Panel/VBox/BtnRestart, AnimatedButton.VariantKind.SECONDARY)
	AnimatedButton.apply(btn_pause_inv, AnimatedButton.VariantKind.NAV)
	AnimatedButton.apply(btn_pause_skills, AnimatedButton.VariantKind.NAV)
	AnimatedButton.apply($PauseOverlay/Center/Panel/VBox/BtnSettings, AnimatedButton.VariantKind.NAV)
	AnimatedButton.apply($PauseOverlay/Center/Panel/VBox/BtnMenu, AnimatedButton.VariantKind.DANGER)
	AnimatedButton.apply($PauseOverlay/Center/Panel/VBox/BtnExit, AnimatedButton.VariantKind.DANGER)
	AnimatedButton.apply(btn_next_level, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply(btn_victory_atlas, AnimatedButton.VariantKind.SECONDARY)
	AnimatedButton.apply(btn_retry, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply(btn_load_save, AnimatedButton.VariantKind.SECONDARY)
	AnimatedButton.apply(btn_go_menu, AnimatedButton.VariantKind.NAV)
	AnimatedButton.apply(btn_go_exit, AnimatedButton.VariantKind.DANGER)
	AnimatedButton.apply(btn_close_note, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply(btn_opt_a, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply(btn_opt_b, AnimatedButton.VariantKind.DANGER)


func _refresh_weapon_icon() -> void:
	var eq_w := ProgressionManager.get_equipped_weapon()
	if eq_w != null and ResourceLoader.exists(eq_w.icon):
		weapon_icon.texture = load(eq_w.icon)
		weapon_icon.modulate = Color.WHITE
		weapon_state_label.text = eq_w.name
		weapon_state_label.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	else:
		var fist_icon := "res://assets/images/ui/unarmed_fist.png"
		if ResourceLoader.exists(fist_icon):
			weapon_icon.texture = load(fist_icon)
		elif ResourceLoader.exists("res://assets/images/ui/app_icon.png"):
			weapon_icon.texture = load("res://assets/images/ui/app_icon.png")
		weapon_icon.modulate = Color(0.85, 0.80, 0.72, 0.85)
		weapon_state_label.text = "Combate Desarmado"
		weapon_state_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))


var _sub_overlay_layer: CanvasLayer = null
var _sub_opened_from_pause: bool = false


func _open_contextual_overlay(scene_path: String, from_pause: bool) -> Node:
	_close_contextual_overlay(false)
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return null
	_sub_opened_from_pause = from_pause
	get_tree().paused = true
	if is_instance_valid(pause_overlay):
		pause_overlay.visible = false
	_sub_overlay_layer = CanvasLayer.new()
	_sub_overlay_layer.layer = 35
	_sub_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sub_overlay_layer)
	var screen := packed.instantiate()
	_sub_overlay_layer.add_child(screen)
	if screen.has_method("setup_context"):
		screen.setup_context(true)
	if screen.has_signal("close_requested"):
		screen.close_requested.connect(func() -> void: _close_contextual_overlay(true))
	return screen


func _close_contextual_overlay(return_to_pause: bool) -> void:
	if _sub_overlay_layer != null and is_instance_valid(_sub_overlay_layer):
		_sub_overlay_layer.queue_free()
		_sub_overlay_layer = null
	if return_to_pause and _sub_opened_from_pause:
		get_tree().paused = true
		_refresh_pause_unlocks()
		if is_instance_valid(pause_overlay):
			pause_overlay.visible = true
	else:
		get_tree().paused = false
		if is_instance_valid(pause_overlay):
			pause_overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if victory_overlay.visible or gameover_overlay.visible or note_overlay.visible or decision_overlay.visible:
		return
	if _sub_overlay_layer != null and is_instance_valid(_sub_overlay_layer):
		return
	if event.is_action_pressed(&"pause"):
		toggle_pause()
	elif event.is_action_pressed(&"open_inventory"):
		if not UnlockManager.is_unlocked("inventory"):
			NotificationManager.post("Inventario Bloqueado", "Recoge tu primer objeto para desbloquear el Inventario.", NotificationManager.Category.ITEM)
			return
		save_requested.emit()
		_open_contextual_overlay(GameManager.SCENE_INVENTORY, pause_overlay.visible)
	elif event.is_action_pressed(&"open_map"):
		get_tree().paused = false
		save_requested.emit()
		GameManager.change_scene(GameManager.SCENE_MAPS)
	elif event.is_action_pressed(&"open_skills"):
		if not UnlockManager.is_unlocked("skills"):
			NotificationManager.post("Habilidades Bloqueadas", "Consigue tu primer punto de habilidad para abrir el árbol.", NotificationManager.Category.SKILL)
			return
		save_requested.emit()
		_open_contextual_overlay(GameManager.SCENE_SKILLS, pause_overlay.visible)


func _refresh_pause_unlocks() -> void:
	btn_pause_inv.visible = UnlockManager.is_unlocked("inventory")
	btn_pause_skills.visible = UnlockManager.is_unlocked("skills")


func toggle_pause() -> void:
	var next := not get_tree().paused
	get_tree().paused = next
	if next:
		if is_instance_valid(chapter_intro):
			chapter_intro.visible = false
		_refresh_pause_unlocks()
		AnimatedPopup.open(pause_overlay, pause_panel)
	else:
		AnimatedPopup.close(pause_overlay, pause_panel)


func set_level_info(lvl: DataModels.LevelData) -> void:
	var m_data: DataModels.MapData = ProgressionManager.maps_by_id.get(lvl.map_id, null)
	if m_data != null and m_data.secret:
		var sec_num := m_data.number - 10 if m_data.number > 10 else m_data.number
		var sec_rom: String = ROMAN[sec_num] if sec_num < ROMAN.size() else str(sec_num)
		chapter_lbl.text = "CAPÍTULO SECRETO %s  •  NIVEL %d" % [sec_rom, lvl.level_number]
	else:
		var chap_num := m_data.number if m_data != null else 1
		var rom: String = ROMAN[chap_num] if chap_num < ROMAN.size() else str(chap_num)
		chapter_lbl.text = "CAPÍTULO %s  •  NIVEL %d" % [rom, lvl.level_number]
	world_lbl.text = (m_data.name if m_data != null else lvl.biome).to_upper()
	var q_txt := ""
	if has_node("/root/QuestManager"):
		var aq: Dictionary = QuestManager.get_active_quest()
		if not aq.is_empty():
			q_txt = "  |  Misión: %s" % str(aq.get("title", ""))
	mission_lbl.text = "%s%s" % [lvl.name, q_txt]

	controls_hint_lbl.text = "[%s/%s] Mover | [%s] Saltar | [%s] Atacar/Combo | [V] Pesado | [Shift] Esquiva | [%s] Especial" % [
		InputManager.get_key_label(&"move_left"),
		InputManager.get_key_label(&"move_right"),
		InputManager.get_key_label(&"jump"),
		InputManager.get_key_label(&"attack"),
		InputManager.get_key_label(&"special_ability"),
	]

	# Present cinematic banner cleanly, then fade out after 3.1s so screen breathes
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	chapter_intro.visible = not lvl.boss_level
	controls_hint.visible = not lvl.boss_level
	if not lvl.boss_level and not UIAnimator.is_reduced_motion():
		chapter_intro.modulate.a = 0.0
		_intro_tween = create_tween()
		_intro_tween.tween_property(chapter_intro, "modulate:a", 1.0, 0.35)
		_intro_tween.tween_interval(3.0)
		_intro_tween.tween_property(chapter_intro, "modulate:a", 0.0, 0.55)
		_intro_tween.tween_callback(func() -> void:
			if is_instance_valid(chapter_intro):
				chapter_intro.visible = false
			if is_instance_valid(controls_hint):
				var twc := create_tween()
				twc.tween_interval(2.0)
				twc.tween_property(controls_hint, "modulate:a", 0.0, 0.5)
				twc.tween_callback(func() -> void:
					if is_instance_valid(controls_hint):
						controls_hint.visible = false
				)
		)


func set_invulnerable(active: bool) -> void:
	invuln_badge.visible = active


func update_health(hp: int, max_hp: int, lives: int) -> void:
	health_bar.set_values(float(hp), float(max_hp), _prev_lives < 0)
	hp_label.text = "%d / %d" % [hp, max_hp]

	var lost_life := (_prev_lives >= 0 and lives < _prev_lives)
	var gained_life := (_prev_lives >= 0 and lives > _prev_lives)
	_prev_lives = lives

	for c in hearts_box.get_children():
		c.queue_free()
	var total_slots := maxi(3, lives)
	for i in range(total_slots):
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(22, 22)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = _tex_heart_full if i < lives else _tex_heart_empty
		hearts_box.add_child(tr)

	if lost_life:
		UIAnimator.animate_unlock_celebration(lives_panel)
		lives_panel.modulate = Color(1.3, 0.55, 0.6)
		var tw := create_tween()
		tw.tween_property(lives_panel, "modulate", Color.WHITE, 0.32)
	elif gained_life:
		UIAnimator.animate_unlock_celebration(lives_panel)


func update_score_time(score: int, elapsed: int, par_time: int, is_trial: bool) -> void:
	if score > _prev_score:
		var delta_pts := score - _prev_score
		score_delta_label.text = "+%d" % delta_pts
		score_delta_label.visible = true
		score_delta_label.modulate.a = 1.0
		UIAnimator.animate_number_pop(score_label)
		if not UIAnimator.is_reduced_motion():
			var tw := create_tween()
			tw.tween_interval(0.9)
			tw.tween_property(score_delta_label, "modulate:a", 0.0, 0.35)
			tw.tween_callback(func() -> void:
				if is_instance_valid(score_delta_label):
					score_delta_label.visible = false
			)
	_prev_score = score
	score_label.text = str(score)

	var mins := elapsed / 60
	var secs := elapsed % 60
	if is_trial:
		var pmins := par_time / 60
		var psecs := par_time % 60
		time_label.text = "%02d:%02d / %02d:%02d" % [mins, secs, pmins, psecs]
		time_label.add_theme_color_override("font_color", UIAnimator.COL_CRIMSON if elapsed > par_time else UIAnimator.COL_GOLD)
	else:
		time_label.text = "%02d:%02d" % [mins, secs]


func update_special_cooldown(remaining: float, total: float) -> void:
	special_title.text = "ESPECIAL [%s]" % InputManager.get_key_label(&"special_ability")
	var ratio := 1.0 if total <= 0.0 else clampf(1.0 - (remaining / total), 0.0, 1.0)
	special_bar.value = ratio * 100.0
	var ready_now := remaining <= 0.05
	if ready_now:
		special_label.text = "LISTO"
		special_label.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
		if not _special_was_ready:
			UIAnimator.animate_unlock_celebration(special_panel)
	else:
		special_label.text = "%.1fs" % remaining
		special_label.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68))
	_special_was_ready = ready_now


func show_boss_bar(boss_name: String, boss_title: String) -> void:
	chapter_intro.visible = false
	boss_bar_panel.visible = true
	boss_title_label.text = "%s — %s" % [boss_name, boss_title]
	UIAnimator.animate_panel_enter(boss_bar_panel, Vector2(0.0, -14.0), 0.28)


func update_boss_bar(hp: int, max_hp: int, phase_name: String, attack_name: String) -> void:
	boss_bar_panel.visible = true
	boss_hp_bar.max_value = maxf(1.0, float(max_hp))
	boss_hp_bar.value = float(hp)
	boss_phase_label.text = "%d / %d  |  %s — %s" % [hp, max_hp, phase_name, attack_name]


func show_note(note: Dictionary) -> void:
	get_tree().paused = true
	note_title.text = str(note.get("title", "Documento"))
	note_meta.text = "Autor: %s  |  Ubicación: %s" % [str(note.get("author", "")), str(note.get("location", ""))]
	note_content.text = str(note.get("content", ""))
	AnimatedPopup.open(note_overlay, note_panel)


func show_decision(dec: Dictionary) -> void:
	get_tree().paused = true
	_active_decision_id = str(dec.get("id", ""))
	dec_context.text = str(dec.get("context", ""))
	dec_prompt.text = str(dec.get("prompt", ""))
	btn_opt_a.text = str(dec.get("option_a", "Opción A"))
	btn_opt_b.text = str(dec.get("option_b", "Opción B"))
	AnimatedPopup.open(decision_overlay, decision_panel)


func _pick_decision(opt: int) -> void:
	AnimatedPopup.close(decision_overlay, decision_panel)
	get_tree().paused = false
	if not _active_decision_id.is_empty():
		NarrativeManager.make_decision(_active_decision_id, opt)
		decision_made.emit(_active_decision_id, opt)


func show_victory(map_name: String, lvl: DataModels.LevelData, elapsed: int, score: int, enemies: int, secrets: int, stars: int) -> void:
	get_tree().paused = true
	AudioManager.play_music("res://assets/audio/music/victory_theme.wav", 0.35)
	var is_map_20 := (lvl.level_number == 20)
	victory_title.text = "¡FELICIDADES! HAS COMPLETADO EL MAPA" if is_map_20 else "¡NIVEL COMPLETADO!"
	var stars_str := "★ ".repeat(stars) + "☆ ".repeat(3 - stars)
	victory_stats.text = "Mapa: %s\nNivel: %s\nCalificación: %s\n\nTiempo: %d s  |  Puntuación: %d\nEnemigos derrotados: %d  |  Secretos hallados: %d\nRecompensa: +%d XP" % [
		map_name, lvl.name, stars_str, elapsed, score, enemies, secrets, lvl.reward_exp
	]
	var next_id := "%s_lvl%d" % [lvl.map_id, lvl.level_number + 1]
	btn_next_level.visible = ProgressionManager.levels_by_id.has(next_id)
	AnimatedPopup.open(victory_overlay, victory_panel)


func show_game_over(elapsed: int, enemies: int, exp_earned: int, lives_left: int) -> void:
	get_tree().paused = true
	AudioManager.play_music("res://assets/audio/music/defeat_theme.wav", 0.4)
	gameover_stats.text = "Tiempo sobrevivido: %d s\nEnemigos derrotados: %d\nXP obtenida: %d\nVidas restantes: %d" % [
		elapsed, enemies, exp_earned, lives_left
	]
	AnimatedPopup.open(gameover_overlay, gameover_panel)
