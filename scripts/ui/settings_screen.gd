extends Control

## Organized 4-category Settings Screen (General, Audio, Controls, Graphics)
## with VSync, category icons, factory reset, real runtime updates, and user://settings.cfg persistence.

signal close_requested

@onready var main_vbox: VBoxContainer = $MainVBox
@onready var tabs: TabContainer = $MainVBox/Tabs
@onready var btn_back: Button = $MainVBox/Header/HeaderHBox/BtnBack
@onready var btn_save: Button = $MainVBox/Header/HeaderHBox/BtnSave

# General
@onready var opt_resolution: OptionButton = $MainVBox/Tabs/General/Pad/GeneralVBox/GenGrid/OptResolution
@onready var slider_ui_scale: HSlider = $MainVBox/Tabs/General/Pad/GeneralVBox/GenGrid/SliderUIScale
@onready var opt_language: OptionButton = $MainVBox/Tabs/General/Pad/GeneralVBox/GenGrid/OptLanguage
@onready var chk_fullscreen: CheckBox = $MainVBox/Tabs/General/Pad/GeneralVBox/ChkFullscreen
@onready var chk_vsync: CheckBox = $MainVBox/Tabs/General/Pad/GeneralVBox/ChkVSync
@onready var btn_reset_all: Button = $MainVBox/Tabs/General/Pad/GeneralVBox/BtnResetAll

# Audio controls
@onready var audio_rows: VBoxContainer = $MainVBox/Tabs/Audio/Pad/AudioVBox/SlidersBox
@onready var chk_mute: CheckBox = $MainVBox/Tabs/Audio/Pad/AudioVBox/MuteRow/ChkMute
@onready var btn_test_sfx: Button = $MainVBox/Tabs/Audio/Pad/AudioVBox/MuteRow/BtnTestSFX
@onready var btn_test_notif: Button = $MainVBox/Tabs/Audio/Pad/AudioVBox/MuteRow/BtnTestNotif

# Controls
@onready var controls_list: VBoxContainer = $MainVBox/Tabs/Controles/ControlsVBox/Scroll/ActionsList
@onready var lbl_rebind_status: Label = $MainVBox/Tabs/Controles/ControlsVBox/StatusLabel
@onready var btn_cancel_rebind: Button = $MainVBox/Tabs/Controles/ControlsVBox/TopControlsBar/BtnCancelRebind
@onready var btn_reset_controls: Button = $MainVBox/Tabs/Controles/ControlsVBox/TopControlsBar/BtnResetControls
@onready var conflict_dialog: ConfirmationDialog = $ConflictDialog

# Graphics
@onready var opt_quality: OptionButton = $MainVBox/Tabs/Gráficos/Pad/GraphicsVBox/Grid/OptQuality
@onready var chk_particles: CheckBox = $MainVBox/Tabs/Gráficos/Pad/GraphicsVBox/ChkParticles
@onready var chk_shadows: CheckBox = $MainVBox/Tabs/Gráficos/Pad/GraphicsVBox/ChkShadows
@onready var chk_effects: CheckBox = $MainVBox/Tabs/Gráficos/Pad/GraphicsVBox/ChkEffects
@onready var chk_camera_shake: CheckBox = $MainVBox/Tabs/Gráficos/Pad/GraphicsVBox/ChkCameraShake
@onready var chk_reduce_motion: CheckBox = $MainVBox/Tabs/Gráficos/Pad/GraphicsVBox/ChkReduceMotion

var _listening_action: StringName = &""
var _pending_conflict_action: StringName = &""
var _pending_conflict_key: int = 0
var _key_buttons: Dictionary = {}
var _in_game_overlay: bool = false


func _ready() -> void:
	btn_back.pressed.connect(_on_back)
	btn_save.pressed.connect(_on_save_all)
	btn_reset_all.pressed.connect(_on_reset_all_settings)
	btn_cancel_rebind.pressed.connect(_cancel_listening)
	btn_reset_controls.pressed.connect(_on_reset_controls)
	conflict_dialog.confirmed.connect(_on_conflict_swap_confirmed)

	StyledButton.apply(btn_save, StyledButton.VariantKind.PRIMARY)
	StyledButton.apply(btn_back, StyledButton.VariantKind.NAV)
	StyledButton.apply(btn_reset_all, StyledButton.VariantKind.DANGER)
	StyledButton.apply(btn_test_sfx, StyledButton.VariantKind.SECONDARY)
	StyledButton.apply(btn_test_notif, StyledButton.VariantKind.SECONDARY)
	StyledButton.apply(btn_cancel_rebind, StyledButton.VariantKind.DANGER)
	StyledButton.apply(btn_reset_controls, StyledButton.VariantKind.DANGER)

	_setup_tab_icons()
	_setup_general_tab()
	_setup_audio_tab()
	_setup_controls_tab()
	_setup_graphics_tab()
	btn_back.text = "PAUSA" if _in_game_overlay else "VOLVER AL MENÚ"
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)
	UIAnimator.animate_panel_enter(main_vbox, Vector2(0.0, 16.0), 0.26)
	tabs.tab_changed.connect(func(_idx: int) -> void:
		var cur := tabs.get_current_tab_control()
		if cur != null:
			UIAnimator.animate_panel_enter(cur, Vector2(10.0, 0.0), 0.18)
	)


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	ResponsiveLayout.apply_screen_frame(main_vbox, self, 1340.0)
	var usable_w := minf(float(m["w"]) - float(m["margin_x"]) * 2.0, 1340.0)
	var field_w := clampf(usable_w * 0.28, 190.0, 340.0)
	for ctl in [opt_resolution, slider_ui_scale, opt_language, opt_quality]:
		if is_instance_valid(ctl):
			ctl.custom_minimum_size.x = field_w
	ResponsiveLayout.fit_dialog(conflict_dialog, self, 0.44, 480.0, 0.26, 200.0)


func _setup_tab_icons() -> void:
	var icons := [
		"res://assets/ui/gui_pack/icon/settings_regular.png",
		"res://assets/ui/gui_pack/icon/sound_on_regular.png",
		"res://assets/icons/medieval/Tools/tools_005_key_gold.png",
		"res://assets/icons/medieval/Materials/materials_023_diamond.png",
	]
	for i in range(mini(icons.size(), tabs.get_tab_count())):
		if ResourceLoader.exists(icons[i]):
			tabs.set_tab_icon(i, load(icons[i]))


func setup_context(is_in_game_overlay: bool) -> void:
	_in_game_overlay = is_in_game_overlay
	if is_instance_valid(btn_back):
		btn_back.text = "PAUSA" if is_in_game_overlay else "VOLVER AL MENÚ"


func _on_back() -> void:
	AudioManager.play_ui_click()
	_apply_settings_from_ui()
	SaveManager.save_settings()
	if _in_game_overlay:
		close_requested.emit()
		return
	var target := GameManager.settings_return_scene if not GameManager.settings_return_scene.is_empty() else GameManager.SCENE_MENU
	GameManager.change_scene(target)


func _unhandled_input(event: InputEvent) -> void:
	if _in_game_overlay and _listening_action.is_empty() and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_on_back()


func _on_save_all() -> void:
	AudioManager.play_ui_click()
	_apply_settings_from_ui()
	SaveManager.save_settings()
	NotificationManager.post("Configuración guardada", "Ajustes generales, audio, controles y gráficos aplicados.", NotificationManager.Category.SKILL)


func _on_reset_all_settings() -> void:
	AudioManager.play_ui_click()
	SaveManager.reset_settings_to_defaults()
	_setup_general_tab()
	_setup_audio_tab()
	_setup_controls_tab()
	_setup_graphics_tab()
	NotificationManager.post("Valores restaurados", "Toda la configuración ha vuelto a sus valores de fábrica.", NotificationManager.Category.SKILL)


func _setup_general_tab() -> void:
	opt_resolution.clear()
	for r in [
		"1024 x 576",
		"1280 x 720 (Recomendada)",
		"1600 x 900",
		"1920 x 1080",
		"2560 x 1440",
		"2560 x 1080 (21:9)",
		"1280 x 800 (16:10)",
		"1024 x 768 (4:3)",
	]:
		opt_resolution.add_item(r)
	opt_resolution.selected = clampi(int(SaveManager.graphics_settings.get("resolution_index", 1)), 0, 7)

	opt_language.clear()
	opt_language.add_item("Español (Oficial)")
	opt_language.add_item("Español (Latinoamérica)")
	opt_language.selected = clampi(int(SaveManager.graphics_settings.get("language_index", 0)), 0, 1)

	slider_ui_scale.value = float(SaveManager.graphics_settings.get("ui_scale", 1.0)) * 100.0
	chk_fullscreen.button_pressed = bool(SaveManager.graphics_settings.get("fullscreen", false))
	chk_vsync.button_pressed = bool(SaveManager.graphics_settings.get("vsync", true))


func _setup_audio_tab() -> void:
	for c in audio_rows.get_children():
		c.queue_free()

	var bus_meta := [
		{"bus": "Master", "label": "Volumen General (Master)"},
		{"bus": "Music", "label": "Música de Fondo"},
		{"bus": "SFX", "label": "Efectos de Combate y Sonido"},
		{"bus": "Ambient", "label": "Sonidos Ambientales"},
		{"bus": "Notifications", "label": "Diálogos y Notificaciones"},
	]
	for item in bus_meta:
		var bus_name := str(item["bus"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)

		var lbl := Label.new()
		lbl.custom_minimum_size = Vector2(260, 0)
		lbl.text = str(item["label"])
		row.add_child(lbl)

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = AudioManager.get_bus_volume(bus_name) * 100.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(slider)

		var val_lbl := Label.new()
		val_lbl.custom_minimum_size = Vector2(54, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.text = "%d%%" % int(slider.value)
		row.add_child(val_lbl)

		slider.value_changed.connect(func(v: float) -> void:
			AudioManager.set_bus_volume(bus_name, v / 100.0)
			val_lbl.text = "%d%%" % int(v)
		)
		audio_rows.add_child(row)

	chk_mute.button_pressed = AudioManager.is_muted()
	chk_mute.toggled.connect(func(on: bool) -> void: AudioManager.set_muted(on))
	btn_test_sfx.pressed.connect(func() -> void: AudioManager.play_sfx("res://assets/audio/sound_effects/attack.wav", 0))
	btn_test_notif.pressed.connect(func() -> void: AudioManager.play_notification())


func _setup_controls_tab() -> void:
	for c in controls_list.get_children():
		c.queue_free()
	_key_buttons.clear()

	for action: StringName in InputManager.ACTION_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = InputManager.get_action_display_name(action)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(220, 36)
		btn.text = InputManager.get_key_label(action)
		StyledButton.apply(btn, StyledButton.VariantKind.NAV)
		btn.pressed.connect(func() -> void: _start_listening(action))
		row.add_child(btn)
		_key_buttons[action] = btn

		controls_list.add_child(row)
	_refresh_control_labels()


func _refresh_control_labels() -> void:
	for action: StringName in _key_buttons.keys():
		var btn: Button = _key_buttons[action]
		if action == _listening_action:
			btn.text = "[ Pulsa una tecla... ]"
		else:
			btn.text = InputManager.get_key_label(action)
	btn_cancel_rebind.visible = (_listening_action != &"")


func _start_listening(action: StringName) -> void:
	_listening_action = action
	lbl_rebind_status.text = "Pulsa la nueva tecla para '%s' (o ESC / Cancelar para abortar)." % InputManager.get_action_display_name(action)
	lbl_rebind_status.add_theme_color_override("font_color", Color(0.96, 0.78, 0.36))
	_refresh_control_labels()


func _cancel_listening() -> void:
	_listening_action = &""
	lbl_rebind_status.text = "Reasignación cancelada."
	lbl_rebind_status.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	_refresh_control_labels()


func _input(event: InputEvent) -> void:
	if _listening_action == &"":
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo:
			var code := int(kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode)
			get_viewport().set_input_as_handled()
			if code == KEY_ESCAPE and _listening_action != &"pause":
				_cancel_listening()
				return
			var conflict := InputManager.rebind_action(_listening_action, code)
			if conflict != &"":
				_pending_conflict_action = _listening_action
				_pending_conflict_key = code
				var key_name := OS.get_keycode_string(code as Key)
				conflict_dialog.dialog_text = "La tecla '%s' ya está asignada a '%s'.\n¿Deseas intercambiar ambas teclas?" % [
					key_name,
					InputManager.get_action_display_name(conflict),
				]
				_listening_action = &""
				_refresh_control_labels()
				conflict_dialog.popup_centered()
			else:
				var assigned_name := InputManager.get_action_display_name(_listening_action)
				_listening_action = &""
				lbl_rebind_status.text = "Tecla actualizada para '%s'." % assigned_name
				lbl_rebind_status.add_theme_color_override("font_color", Color(0.24, 0.90, 0.55))
				SaveManager.save_settings()
				_refresh_control_labels()


func _on_conflict_swap_confirmed() -> void:
	if _pending_conflict_action != &"":
		InputManager.force_rebind_action(_pending_conflict_action, _pending_conflict_key)
		SaveManager.save_settings()
		lbl_rebind_status.text = "Teclas intercambiadas correctamente."
		lbl_rebind_status.add_theme_color_override("font_color", Color(0.24, 0.90, 0.55))
		_pending_conflict_action = &""
		_refresh_control_labels()


func _on_reset_controls() -> void:
	_listening_action = &""
	InputManager.reset_to_defaults()
	SaveManager.save_settings()
	_refresh_control_labels()
	lbl_rebind_status.text = "Controles originales restaurados."
	lbl_rebind_status.add_theme_color_override("font_color", Color(0.24, 0.90, 0.55))


func _setup_graphics_tab() -> void:
	opt_quality.clear()
	for q in ["Baja", "Media", "Alta (Cinemática)"]:
		opt_quality.add_item(q)
	var q_map := {"LOW": 0, "MEDIUM": 1, "HIGH": 2}
	opt_quality.selected = int(q_map.get(str(SaveManager.graphics_settings.get("quality", "HIGH")), 2))

	chk_particles.button_pressed = bool(SaveManager.graphics_settings.get("particles", true))
	chk_shadows.button_pressed = bool(SaveManager.graphics_settings.get("shadows", true))
	chk_effects.button_pressed = bool(SaveManager.graphics_settings.get("effects", true))
	chk_camera_shake.button_pressed = bool(SaveManager.graphics_settings.get("camera_shake", true))
	chk_reduce_motion.button_pressed = bool(SaveManager.graphics_settings.get("reduce_motion", false))


func _apply_settings_from_ui() -> void:
	var q_rev := ["LOW", "MEDIUM", "HIGH"]
	SaveManager.graphics_settings["resolution_index"] = opt_resolution.selected
	SaveManager.graphics_settings["language_index"] = opt_language.selected
	SaveManager.graphics_settings["ui_scale"] = slider_ui_scale.value / 100.0
	SaveManager.graphics_settings["fullscreen"] = chk_fullscreen.button_pressed
	SaveManager.graphics_settings["vsync"] = chk_vsync.button_pressed
	SaveManager.graphics_settings["quality"] = q_rev[clampi(opt_quality.selected, 0, 2)]
	SaveManager.graphics_settings["particles"] = chk_particles.button_pressed
	SaveManager.graphics_settings["shadows"] = chk_shadows.button_pressed
	SaveManager.graphics_settings["effects"] = chk_effects.button_pressed
	SaveManager.graphics_settings["camera_shake"] = chk_camera_shake.button_pressed
	SaveManager.graphics_settings["reduce_motion"] = chk_reduce_motion.button_pressed
	SaveManager.apply_graphics_settings()
