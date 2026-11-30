extends Control

## ECLIPSE: El Último Umbral — Cinematic Main Menu:
## - ZERO characters on screen; dark obsidian gothic eclipse atmosphere fills the right & center.
## - Primary navigation positioned in bottom-left vertical stack:
##   * No valid save -> ONLY NUEVA PARTIDA, CONFIGURACIÓN, SALIR.
##   * Valid save -> CONTINUAR, NUEVA PARTIDA, CONFIGURACIÓN, SALIR + compact unlocked diary icons.
## - Choreographed entrance sequence + reduced-motion accessibility support.

@onready var bottom_left_nav: PanelContainer = $BottomLeftNav
@onready var primary_buttons: VBoxContainer = $BottomLeftNav/NavVBox/PrimaryButtons
@onready var btn_continue: Button = $BottomLeftNav/NavVBox/PrimaryButtons/BtnContinue
@onready var btn_new_game: Button = $BottomLeftNav/NavVBox/PrimaryButtons/BtnNewGame
@onready var btn_settings: Button = $BottomLeftNav/NavVBox/PrimaryButtons/BtnSettings
@onready var btn_exit: Button = $BottomLeftNav/NavVBox/PrimaryButtons/BtnExit
@onready var btn_credits: Button = $BottomLeftNav/NavVBox/FooterRow/BtnCredits

@onready var diary_dock: VBoxContainer = $BottomLeftNav/NavVBox/DiaryDock
@onready var slot_opt: OptionButton = $BottomLeftNav/NavVBox/DiaryDock/SlotRow/SlotOpt
@onready var lbl_summary: Label = $BottomLeftNav/NavVBox/DiaryDock/SlotRow/SummaryLabel
@onready var unlocked_row: HBoxContainer = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow
@onready var btn_maps: Button = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow/BtnMaps
@onready var btn_inventory: Button = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow/BtnInventory
@onready var btn_weapons: Button = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow/BtnWeapons
@onready var btn_skills: Button = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow/BtnSkills
@onready var btn_achievements: Button = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow/BtnAchievements
@onready var btn_endings: Button = $BottomLeftNav/NavVBox/DiaryDock/UnlockedRow/BtnEndings

@onready var right_showcase: Control = $RightShowcase
@onready var logo_tex: TextureRect = $RightShowcase/TitleVBox/LogoTexture
@onready var title_divider: ColorRect = $RightShowcase/TitleVBox/TitleDivider
@onready var tagline_label: Label = $RightShowcase/TitleVBox/TaglineLabel
@onready var bg_texture: TextureRect = $BackdropStage/BgLayer/BgTexture
@onready var corona_glow: Sprite2D = $BackdropStage/BgLayer/CoronaGlow
@onready var mist_layer: ColorRect = $BackdropStage/MistLayer
@onready var ember_particles: GPUParticles2D = $BackdropStage/EmberParticles
@onready var menu_anim: AnimationPlayer = $MenuAnimPlayer
@onready var intro_curtain: ColorRect = $IntroCurtain

# Modals
@onready var new_game_modal: Control = $NewGameModal
@onready var new_game_panel: PanelContainer = $NewGameModal/Center/Panel
@onready var opt_new_slot: OptionButton = $NewGameModal/Center/Panel/VBox/Grid/OptNewSlot
@onready var alias_edit: LineEdit = $NewGameModal/Center/Panel/VBox/Grid/AliasEdit
@onready var opt_new_class: OptionButton = $NewGameModal/Center/Panel/VBox/Grid/StylePickRow/OptNewClass
@onready var btn_explore_styles: Button = $NewGameModal/Center/Panel/VBox/Grid/StylePickRow/BtnExploreStyles
@onready var style_summary_label: Label = $NewGameModal/Center/Panel/VBox/StyleSummaryLabel
@onready var warn_label: Label = $NewGameModal/Center/Panel/VBox/WarnLabel
@onready var btn_cancel_new: Button = $NewGameModal/Center/Panel/VBox/BtnRow/BtnCancelNew
@onready var btn_confirm_new: Button = $NewGameModal/Center/Panel/VBox/BtnRow/BtnConfirmNew

@onready var exit_modal: Control = $ExitConfirmModal
@onready var exit_panel: PanelContainer = $ExitConfirmModal/Center/Panel
@onready var btn_cancel_exit: Button = $ExitConfirmModal/Center/Panel/VBox/BtnRow/BtnCancelExit
@onready var btn_confirm_exit: Button = $ExitConfirmModal/Center/Panel/VBox/BtnRow/BtnConfirmExit
@onready var credits_dialog: AcceptDialog = $CreditsDialog

var _slot_ids: Array[String] = []
var _style_ids: Array[String] = []
var _style_modal: StyleSelectionModal = null
const CAMPAIGN_SLOTS := ["slot_1", "slot_2", "slot_3"]


func _ready() -> void:
	SaveManager.ensure_local_profile()
	AudioManager.stop_ambient()
	AudioManager.play_music("res://assets/audio/music/cinematic_main_theme.wav", 0.6)

	_setup_stage()
	_apply_styles()
	_wire_signals()
	refresh_menu_state()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)
	call_deferred("_play_intro_sequence")


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	var w: float = vp.x
	var h: float = vp.y
	var mx := clampf(w * 0.032, 18.0, 56.0)
	var my := clampf(h * 0.04, 16.0, 42.0)

	# 1. Backdrop stage fills ANY aspect ratio (16:9, 21:9, 16:10, 4:3) with overscan for drift
	if is_instance_valid(bg_texture):
		var tex_aspect := 16.0 / 9.0
		if bg_texture.texture != null and bg_texture.texture.get_height() > 0:
			tex_aspect = float(bg_texture.texture.get_width()) / float(bg_texture.texture.get_height())
		ResponsiveLayout.fit_cover_rect(bg_texture, vp, tex_aspect, 36.0)
	if is_instance_valid(corona_glow):
		corona_glow.position = Vector2(w * 0.73, h * 0.24)
		corona_glow.scale = Vector2.ONE * clampf((h / 720.0) * 1.45, 1.05, 2.2)
	if is_instance_valid(mist_layer):
		mist_layer.position = Vector2(-24.0, h * 0.67)
		mist_layer.size = Vector2(w + 48.0, h * 0.37)
	if is_instance_valid(ember_particles):
		ember_particles.position = Vector2(w * 0.5, h * 0.56)
		var mat := ember_particles.process_material as ParticleProcessMaterial
		if mat != null:
			mat.emission_box_extents = Vector3(w * 0.52, h * 0.52, 1.0)

	# 2. Bottom-left navigation dock anchored safely without overflowing compact viewports
	var nav_w := clampf(w * 0.29, 300.0, 430.0)
	if is_instance_valid(bottom_left_nav):
		bottom_left_nav.anchor_left = 0.0
		bottom_left_nav.anchor_right = 0.0
		bottom_left_nav.anchor_top = 1.0
		bottom_left_nav.anchor_bottom = 1.0
		bottom_left_nav.offset_left = mx
		bottom_left_nav.offset_right = mx + nav_w
		bottom_left_nav.offset_bottom = -my
		bottom_left_nav.offset_top = -my - 10.0

	var btn_h := clampf(h * 0.064, 34.0, 52.0)
	for b in [btn_continue, btn_new_game, btn_settings, btn_exit]:
		if is_instance_valid(b):
			b.custom_minimum_size = Vector2(0.0, btn_h)

	# 3. Right showcase clears nav dock cleanly and scales logo proportionally
	if is_instance_valid(right_showcase):
		var right_min_x := maxf(mx + nav_w + 26.0, w * 0.43)
		right_showcase.anchor_left = clampf(right_min_x / maxf(1.0, w), 0.36, 0.55)
		right_showcase.anchor_right = clampf((w - mx) / maxf(1.0, w), 0.88, 0.98)
		right_showcase.anchor_top = 0.10 if bool(m["is_tall"]) else 0.12
		right_showcase.anchor_bottom = 0.64
		var showcase_w := maxf(260.0, (right_showcase.anchor_right - right_showcase.anchor_left) * w)
		if is_instance_valid(logo_tex):
			logo_tex.custom_minimum_size = Vector2(clampf(showcase_w * 0.88, 250.0, 660.0), clampf(h * 0.24, 96.0, 210.0))
		if is_instance_valid(title_divider):
			title_divider.custom_minimum_size = Vector2(clampf(showcase_w * 0.72, 200.0, 540.0), 2.0)
		if is_instance_valid(tagline_label):
			tagline_label.custom_minimum_size = Vector2(clampf(showcase_w * 0.84, 220.0, 580.0), 0.0)

	# 4. Modals & Dialogs fit cleanly in all resolutions
	var ng_size := ResponsiveLayout.fit_modal(new_game_panel, self, 540.0, 0.0, 0.90)
	if is_instance_valid(alias_edit):
		alias_edit.custom_minimum_size = Vector2(clampf(ng_size.x * 0.48, 160.0, 320.0), 38.0)
	ResponsiveLayout.fit_modal(exit_panel, self, 440.0, 0.0, 0.86)
	ResponsiveLayout.fit_dialog(credits_dialog, self, 0.48, 560.0, 0.38, 300.0)


func _setup_stage() -> void:
	var reduce_motion := UIAnimator.is_reduced_motion()
	ember_particles.emitting = bool(SaveManager.graphics_settings.get("particles", true)) and not reduce_motion
	if not reduce_motion and menu_anim.has_animation("eclipse_drift"):
		menu_anim.play("eclipse_drift")


func _apply_styles() -> void:
	AnimatedPanel.apply(bottom_left_nav, Color(0.79, 0.61, 0.26, 0.72), Color(0.043, 0.047, 0.075, 0.84))
	AnimatedPanel.apply(new_game_panel)
	AnimatedPanel.apply(exit_panel)

	AnimatedButton.apply(btn_continue, AnimatedButton.VariantKind.PRIMARY, "res://assets/icons/medieval/Tools/tools_002_torch_lit.png")
	AnimatedButton.apply(btn_new_game, AnimatedButton.VariantKind.SECONDARY, "res://assets/icons/medieval/Weapons/weapons_001_sword.png")
	AnimatedButton.apply(btn_settings, AnimatedButton.VariantKind.SECONDARY, "res://assets/ui/gui_pack/icon/settings_regular.png")
	AnimatedButton.apply(btn_exit, AnimatedButton.VariantKind.DANGER, "res://assets/ui/gui_pack/icon/close_regular.png")
	AnimatedButton.apply(btn_credits, AnimatedButton.VariantKind.GHOST)

	AnimatedIconButton.apply(btn_maps, "res://assets/icons/medieval/Tools/tools_010_scroll_red.png", "Atlas de Mundos")
	AnimatedIconButton.apply(btn_inventory, "res://assets/icons/medieval/Chests/chest_005_gold_closed.png", "Inventario")
	AnimatedIconButton.apply(btn_weapons, "res://assets/icons/medieval/Weapons/weapons_001_sword.png", "Armas Descubiertas")
	AnimatedIconButton.apply(btn_skills, "res://assets/icons/medieval/Materials/materials_023_diamond.png", "Árbol de Habilidades")
	AnimatedIconButton.apply(btn_achievements, "res://assets/icons/medieval/Materials/materials_022_coin.png", "Logros y Hazañas")
	AnimatedIconButton.apply(btn_endings, "res://assets/icons/medieval/Tools/tools_006_book_red.png", "Crónica de Finales", UIAnimator.COL_CRIMSON)

	AnimatedButton.apply(btn_confirm_new, AnimatedButton.VariantKind.PRIMARY)
	AnimatedButton.apply(btn_cancel_new, AnimatedButton.VariantKind.SECONDARY)
	AnimatedButton.apply(btn_explore_styles, AnimatedButton.VariantKind.NAV)
	AnimatedButton.apply(btn_confirm_exit, AnimatedButton.VariantKind.DANGER)
	AnimatedButton.apply(btn_cancel_exit, AnimatedButton.VariantKind.SECONDARY)

	if _style_modal == null:
		_style_modal = StyleSelectionModal.new()
		_style_modal.style_confirmed.connect(_on_style_modal_confirmed)
		add_child(_style_modal)


func _play_intro_sequence() -> void:
	if UIAnimator.is_reduced_motion():
		intro_curtain.visible = false
		return
	intro_curtain.visible = true
	intro_curtain.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(intro_curtain, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(intro_curtain):
			intro_curtain.visible = false
	)
	UIAnimator.animate_panel_enter(right_showcase, Vector2(22.0, -10.0), 0.48, 0.10)
	UIAnimator.animate_panel_enter(bottom_left_nav, Vector2(-18.0, 22.0), 0.36, 0.16)
	UIAnimator.stagger_children(primary_buttons, Vector2(-18.0, 0.0), 0.055, 0.22)


func _wire_signals() -> void:
	btn_continue.pressed.connect(_on_continue)
	btn_new_game.pressed.connect(_open_new_game_modal)
	btn_settings.pressed.connect(_on_settings)
	btn_exit.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		AnimatedPopup.open(exit_modal, exit_panel)
		btn_cancel_exit.grab_focus()
	)
	btn_credits.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		credits_dialog.popup_centered()
	)

	btn_maps.pressed.connect(func() -> void: _nav(GameManager.SCENE_MAPS))
	btn_inventory.pressed.connect(func() -> void:
		Engine.set_meta("inventory_start_tab", 0)
		_nav(GameManager.SCENE_INVENTORY)
	)
	btn_weapons.pressed.connect(func() -> void:
		Engine.set_meta("inventory_start_tab", 0)
		_nav(GameManager.SCENE_INVENTORY)
	)
	btn_skills.pressed.connect(func() -> void: _nav(GameManager.SCENE_SKILLS))
	btn_achievements.pressed.connect(func() -> void: _nav(GameManager.SCENE_ACHIEVEMENTS))
	btn_endings.pressed.connect(func() -> void: _nav(GameManager.SCENE_ENDINGS))

	btn_cancel_new.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		AnimatedPopup.close(new_game_modal, new_game_panel)
	)
	btn_confirm_new.pressed.connect(_on_new_game_confirmed)
	opt_new_slot.item_selected.connect(_update_new_slot_warning)
	opt_new_class.item_selected.connect(_on_style_dropdown_changed)
	btn_explore_styles.pressed.connect(_on_open_style_browser)
	alias_edit.text_submitted.connect(func(_t: String) -> void: _on_new_game_confirmed())
	alias_edit.text_changed.connect(_on_alias_text_changed)

	btn_cancel_exit.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		AnimatedPopup.close(exit_modal, exit_panel)
	)
	btn_confirm_exit.pressed.connect(func() -> void:
		if SaveManager.has_valid_campaign_save():
			SaveManager.save_game()
		get_tree().quit()
	)
	slot_opt.item_selected.connect(_on_slot_switched)


func refresh_menu_state(force_has_save: int = -1) -> void:
	var has_save_file := SaveManager.has_valid_campaign_save() if force_has_save < 0 else (force_has_save > 0)
	btn_continue.visible = has_save_file
	AnimatedButton.apply(
		btn_new_game,
		AnimatedButton.VariantKind.SECONDARY if has_save_file else AnimatedButton.VariantKind.PRIMARY,
		"res://assets/icons/medieval/Weapons/weapons_001_sword.png"
	)

	diary_dock.visible = has_save_file
	if not has_save_file:
		btn_new_game.grab_focus()
		return

	_populate_slot_selector()
	_refresh_diary_dock()
	btn_continue.grab_focus()


func _populate_slot_selector() -> void:
	slot_opt.clear()
	_slot_ids = SaveManager.list_available_save_slots()
	var sel_idx := 0
	for i in range(_slot_ids.size()):
		var sid: String = str(_slot_ids[i])
		var info := SaveManager.get_slot_summary(sid)
		var label_str := "%s (Nv.%d)" % [str(info.get("player_name", sid)), int(info.get("level", 1))]
		slot_opt.add_item(label_str, i)
		if sid == SaveManager.current_profile_id:
			sel_idx = i
	if slot_opt.item_count > 0:
		slot_opt.selected = sel_idx


func _on_slot_switched(idx: int) -> void:
	if idx < 0 or idx >= _slot_ids.size():
		return
	AudioManager.play_ui_click()
	SaveManager.load_game(_slot_ids[idx])
	refresh_menu_state()


func _refresh_diary_dock() -> void:
	var main_done := ProgressionManager.get_completed_main_level_count()
	lbl_summary.text = "Nv.%d • %d/200" % [ProgressionManager.level, main_done]

	var cp: Dictionary = ProgressionManager.checkpoint_state
	if bool(cp.get("in_active_level", false)):
		var lid := str(cp.get("level_id", ProgressionManager.current_level_id))
		var lvl_obj: DataModels.LevelData = ProgressionManager.levels_by_id.get(lid, null)
		btn_continue.text = "CONTINUAR (%s)" % (lvl_obj.name.substr(0, 18) if lvl_obj != null else lid)
	else:
		btn_continue.text = "CONTINUAR"

	btn_maps.visible = true
	btn_inventory.visible = UnlockManager.is_unlocked("inventory")
	btn_weapons.visible = UnlockManager.is_unlocked("weapons")
	btn_skills.visible = UnlockManager.is_unlocked("skills")
	btn_achievements.visible = UnlockManager.is_unlocked("achievements")
	btn_endings.visible = UnlockManager.is_unlocked("endings_gallery") and NarrativeManager.unlocked_endings.size() > 0


func _open_new_game_modal() -> void:
	AudioManager.play_ui_click()
	opt_new_slot.clear()
	for i in range(CAMPAIGN_SLOTS.size()):
		var sid: String = str(CAMPAIGN_SLOTS[i])
		var info: Dictionary = SaveManager.get_slot_summary(sid)
		var tag := "Vacía" if not bool(info.get("exists", false)) else "Ocupada: %s Nv.%d" % [str(info["player_name"]), int(info["level"])]
		opt_new_slot.add_item("Ranura %d (%s)" % [i + 1, tag], i)

	_style_ids.clear()
	opt_new_class.clear()
	var styles := CombatStyleRegistry.get_all_styles()
	for i in range(styles.size()):
		var st := styles[i]
		var st_id := str(st.get("id", "duelist"))
		_style_ids.append(st_id)
		opt_new_class.add_item("%s — %s" % [str(st.get("name", "")), str(st.get("title", ""))], i)
	if opt_new_class.item_count > 0:
		opt_new_class.selected = 0
		_on_style_dropdown_changed(0)

	if alias_edit.text.strip_edges().is_empty():
		alias_edit.text = "Viajero"
	alias_edit.editable = true
	alias_edit.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_new_slot_warning(0)
	AnimatedPopup.open(new_game_modal, new_game_panel)
	call_deferred("_focus_alias_edit")


func _focus_alias_edit() -> void:
	if is_instance_valid(alias_edit) and new_game_modal.visible:
		alias_edit.grab_focus()
		alias_edit.caret_column = alias_edit.text.length()
		alias_edit.select_all()


func _on_alias_text_changed(new_text: String) -> void:
	if new_text.strip_edges().is_empty():
		warn_label.text = "⚠ Escribe un Nombre del Viajero válido para tu campaña."
		warn_label.add_theme_color_override("font_color", Color(0.98, 0.42, 0.38))
	else:
		_update_new_slot_warning(opt_new_slot.selected)


func _on_style_dropdown_changed(idx: int) -> void:
	if idx < 0 or idx >= _style_ids.size():
		return
	var st := CombatStyleRegistry.get_style(_style_ids[idx])
	style_summary_label.text = "%s (%s) • HP %+d | Daño %+d | Def %+d | Vel %+d" % [
		str(st.get("evade_name", "")),
		str(st.get("title", "")),
		int(st.get("bonus_hp", 0)),
		int(st.get("bonus_damage", 0)),
		int(st.get("bonus_defense", 0)),
		int(st.get("bonus_speed", 0)),
	]
	style_summary_label.add_theme_color_override("font_color", Color(str(st.get("accent_color", "#9fc8ff"))))


func _on_open_style_browser() -> void:
	AudioManager.play_ui_click()
	var idx := clampi(opt_new_class.selected, 0, maxi(0, _style_ids.size() - 1))
	var cur_id := _style_ids[idx] if not _style_ids.is_empty() else "duelist"
	if _style_modal != null:
		_style_modal.open_for_style(cur_id)


func _on_style_modal_confirmed(style_id: String) -> void:
	var idx := _style_ids.find(style_id)
	if idx >= 0:
		opt_new_class.selected = idx
		_on_style_dropdown_changed(idx)


func _update_new_slot_warning(idx: int) -> void:
	var sid: String = str(CAMPAIGN_SLOTS[clampi(idx, 0, CAMPAIGN_SLOTS.size() - 1)])
	if SaveManager.has_save(sid):
		warn_label.text = "⚠ Atención: esta ranura ya tiene una partida guardada. Si continúas, se sobrescribirá."
		warn_label.add_theme_color_override("font_color", Color(0.96, 0.56, 0.32))
	else:
		warn_label.text = "Elige una ranura, escribe el Nombre del Viajero y selecciona uno de los 10 estilos de combate."
		warn_label.add_theme_color_override("font_color", UIAnimator.COL_IVORY)


func _on_new_game_confirmed() -> void:
	var alias := alias_edit.text.strip_edges()
	if alias.is_empty():
		AudioManager.play_sfx("res://assets/audio/sound_effects/player_hurt.wav")
		warn_label.text = "⚠ El Nombre del Viajero no puede estar vacío."
		warn_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34))
		_focus_alias_edit()
		return
	AudioManager.play_ui_click()
	var sid: String = str(CAMPAIGN_SLOTS[clampi(opt_new_slot.selected, 0, CAMPAIGN_SLOTS.size() - 1)])
	var cid: String = _style_ids[clampi(opt_new_class.selected, 0, maxi(0, _style_ids.size() - 1))] if not _style_ids.is_empty() else "duelist"
	AnimatedPopup.close(new_game_modal, new_game_panel)
	SaveManager.start_new_campaign(sid, alias, cid)
	refresh_menu_state()
	GameManager.active_level = ProgressionManager.levels_by_id.get("map_1_lvl1", null)
	GameManager.play_cutscene("intro", GameManager.SCENE_LEVEL)


func _nav(scene_path: String) -> void:
	AudioManager.play_ui_click()
	AnimatedPanel.dismiss(bottom_left_nav, Vector2(-12.0, 12.0), 0.14)
	GameManager.change_scene(scene_path)


func _on_settings() -> void:
	AudioManager.play_ui_click()
	GameManager.settings_return_scene = GameManager.SCENE_MENU
	_nav(GameManager.SCENE_SETTINGS)


func _on_continue() -> void:
	AudioManager.play_ui_click()
	AnimatedPanel.dismiss(bottom_left_nav, Vector2(-12.0, 12.0), 0.14)
	GameManager.continue_campaign(SaveManager.current_profile_id)
