class_name StyleSelectionModal
extends Control

## Interactive 10-Combat-Style Selector & Preview Drawer:
## Allows comparing stats, active/passive skills, evasion mechanics, movesets,
## and compatible weapon categories with honest ownership status (never grants unowned weapons).

signal style_confirmed(style_id: String)

var _styles: Array[Dictionary] = []
var _selected_id: String = "duelist"
var _list_box: VBoxContainer
var _style_buttons: Dictionary = {}
var _lbl_title: Label
var _lbl_sub: Label
var _lbl_desc: RichTextLabel
var _lbl_stats: Label
var _lbl_moves: Label
var _lbl_skills: RichTextLabel
var _lbl_weapons: RichTextLabel
var _list_scroll: ScrollContainer
var _btn_confirm: Button
var _btn_cancel: Button
var _panel: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.86)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(860, 520)
	AnimatedPanel.apply(_panel, UIAnimator.COL_GOLD, Color(0.05, 0.055, 0.09, 0.96))
	center.add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_panel.add_child(outer)

	var hdr := Label.new()
	hdr.text = "SELECCIÓN DE ESTILO DE COMBATE (10 ESTILOS DEL UMBRAL)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	outer.add_child(hdr)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	outer.add_child(body)

	_list_scroll = ScrollContainer.new()
	_list_scroll.custom_minimum_size = Vector2(250, 0)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_list_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	_list_scroll.add_child(_list_box)

	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	AnimatedPanel.apply(detail_panel, Color(0.42, 0.36, 0.24, 0.7), Color(0.07, 0.075, 0.12, 0.92))
	body.add_child(detail_panel)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(detail_scroll)

	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_theme_constant_override("separation", 10)
	detail_scroll.add_child(dv)

	_lbl_title = Label.new()
	_lbl_title.add_theme_font_size_override("font_size", 24)
	dv.add_child(_lbl_title)

	_lbl_sub = Label.new()
	_lbl_sub.add_theme_font_size_override("font_size", 14)
	_lbl_sub.add_theme_color_override("font_color", UIAnimator.COL_IVORY)
	dv.add_child(_lbl_sub)

	_lbl_desc = RichTextLabel.new()
	_lbl_desc.fit_content = true
	_lbl_desc.bbcode_enabled = true
	_lbl_desc.custom_minimum_size = Vector2(0, 44)
	dv.add_child(_lbl_desc)

	_lbl_stats = Label.new()
	_lbl_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_stats.add_theme_color_override("font_color", Color(0.95, 0.86, 0.56))
	dv.add_child(_lbl_stats)

	_lbl_moves = Label.new()
	_lbl_moves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_moves.add_theme_color_override("font_color", Color(0.78, 0.90, 0.98))
	dv.add_child(_lbl_moves)

	_lbl_skills = RichTextLabel.new()
	_lbl_skills.fit_content = true
	_lbl_skills.bbcode_enabled = true
	dv.add_child(_lbl_skills)

	_lbl_weapons = RichTextLabel.new()
	_lbl_weapons.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lbl_weapons.bbcode_enabled = true
	dv.add_child(_lbl_weapons)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	outer.add_child(btn_row)

	_btn_cancel = Button.new()
	_btn_cancel.text = "VOLVER"
	_btn_cancel.custom_minimum_size = Vector2(180, 42)
	AnimatedButton.apply(_btn_cancel, AnimatedButton.VariantKind.SECONDARY)
	_btn_cancel.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		AnimatedPopup.close(self, _panel)
	)
	btn_row.add_child(_btn_cancel)

	_btn_confirm = Button.new()
	_btn_confirm.text = "CONFIRMAR ESTILO"
	_btn_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_confirm.custom_minimum_size = Vector2(240, 42)
	AnimatedButton.apply(_btn_confirm, AnimatedButton.VariantKind.PRIMARY)
	_btn_confirm.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		style_confirmed.emit(_selected_id)
		AnimatedPopup.close(self, _panel)
	)
	btn_row.add_child(_btn_confirm)


func _apply_responsive_layout() -> void:
	var psize := ResponsiveLayout.fit_modal(_panel, self, 1080.0, 620.0, 0.88, 0.86)
	if is_instance_valid(_list_scroll):
		_list_scroll.custom_minimum_size = Vector2(clampf(psize.x * 0.27, 200.0, 290.0), 0.0)
	if is_instance_valid(_btn_cancel):
		_btn_cancel.custom_minimum_size = Vector2(clampf(psize.x * 0.18, 120.0, 190.0), 40.0)
	if is_instance_valid(_btn_confirm):
		_btn_confirm.custom_minimum_size = Vector2(clampf(psize.x * 0.26, 170.0, 260.0), 40.0)


func open_for_style(initial_style_id: String = "duelist") -> void:
	_apply_responsive_layout()
	_styles = CombatStyleRegistry.get_all_styles()
	_selected_id = CombatStyleRegistry.normalize_style_id(initial_style_id)
	_populate_list()
	_select_style(_selected_id)
	AnimatedPopup.open(self, _panel)
	_btn_confirm.grab_focus()


func _populate_list() -> void:
	for c in _list_box.get_children():
		c.queue_free()
	_style_buttons.clear()
	for st in _styles:
		var sid := str(st.get("id", ""))
		var b := Button.new()
		b.text = str(st.get("name", sid))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 38)
		AnimatedButton.apply(b, AnimatedButton.VariantKind.SECONDARY)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_select_style(sid)
		)
		_list_box.add_child(b)
		_style_buttons[sid] = b


func _select_style(sid: String) -> void:
	_selected_id = CombatStyleRegistry.normalize_style_id(sid)
	var st := CombatStyleRegistry.get_style(_selected_id)
	for k: String in _style_buttons.keys():
		var btn: Button = _style_buttons[k]
		if k == _selected_id:
			btn.modulate = Color(1.18, 1.06, 0.85)
		else:
			btn.modulate = Color.WHITE

	var accent := Color(str(st.get("accent_color", "#e8c468")))
	_lbl_title.text = str(st.get("name", "")).to_upper()
	_lbl_title.add_theme_color_override("font_color", accent)
	_lbl_sub.text = str(st.get("title", ""))
	_lbl_desc.text = str(st.get("description", ""))

	var hp_s := "%+d" % int(st.get("bonus_hp", 0))
	var dmg_s := "%+d" % int(st.get("bonus_damage", 0))
	var def_s := "%+d" % int(st.get("bonus_defense", 0))
	var spd_s := "%+d" % int(st.get("bonus_speed", 0))
	var crit_pct := int(round(float(st.get("crit_bonus", 0.0)) * 100.0))
	var cad_pct := int(round((float(st.get("combo_speed_mult", 1.0)) - 1.0) * 100.0))
	_lbl_stats.text = "Estadísticas: Vida %s | Daño %s | Defensa %s | Velocidad %s | Crítico +%d%% | Cadencia %+d%%" % [
		hp_s, dmg_s, def_s, spd_s, crit_pct, cad_pct
	]
	_lbl_moves.text = "Evasión (%s) • %s" % [str(st.get("evade_name", "Esquiva")), str(st.get("moveset_summary", ""))]

	var sk_lines := PackedStringArray(["[color=#e8c468][b]Habilidades del Estilo:[/b][/color]"])
	for sk in st.get("skills", []):
		sk_lines.append("• " + str(sk))
	_lbl_skills.text = "\n".join(sk_lines)

	var w_lines := PackedStringArray(["[color=#9ecfff][b]Armas Compatibles (sin regalos gratuitos — se obtienen en campaña):[/b][/color]"])
	for wid in st.get("compatible_weapons", []):
		var wid_s := str(wid)
		var it: DataModels.ItemData = ProgressionManager.items_by_id.get(wid_s, null)
		var wname := it.name if it != null else wid_s
		var owned := ProgressionManager.has_item(wid_s)
		var tag := "[color=#5cf28c]✔ Poseída[/color]" if owned else "[color=#9ca3af]🔒 Por descubrir[/color]"
		w_lines.append("• %s  —  %s" % [wname, tag])
	_lbl_weapons.text = "\n".join(w_lines)
