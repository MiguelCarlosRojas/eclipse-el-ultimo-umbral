class_name ItemInspectModal
extends CanvasLayer

## Full-screen responsive item inspection overlay (78% x 82% viewport) for
## Weapons, Armors, Consumables, Relics, Keys & Documents with real stats,
## live comparisons, non-mutating armor preview, and prev/next navigation.

signal inventory_action_performed

const RARITY_COLORS: Dictionary = {
	"COMMON": Color(0.72, 0.75, 0.80),
	"RARE": Color(0.25, 0.56, 0.95),
	"EPIC": Color(0.68, 0.30, 0.95),
	"LEGENDARY": Color(0.96, 0.67, 0.16),
	"SECRET": Color(0.94, 0.25, 0.36),
}

const RARITY_LABELS: Dictionary = {
	"COMMON": "COMÚN",
	"RARE": "RARO",
	"EPIC": "ÉPICO",
	"LEGENDARY": "LEGENDARIO",
	"SECRET": "SECRETO",
}

const CATEGORY_META: Dictionary = {
	"WEAPON": {"label": "ARMA DE COMBATE", "icon": "res://assets/icons/medieval/Weapons/weapons_001_sword.png"},
	"ARMOR": {"label": "VESTIMENTA PROTECTORA", "icon": "res://assets/icons/medieval/Armor/armor_009_armor_chest.png"},
	"CONSUMABLE": {"label": "CONSUMIBLE TÁCTICO", "icon": "res://assets/icons/medieval/Potions/potion_002_small_red.png"},
	"RELIC": {"label": "RELIQUIA ARCANA", "icon": "res://assets/icons/rpg_props/magic_dust_01.png"},
	"KEY": {"label": "LLAVE ÚNICA", "icon": "res://assets/icons/medieval/Tools/tools_005_key_gold.png"},
	"DOCUMENT": {"label": "DOCUMENTO CLASIFICADO", "icon": "res://assets/icons/medieval/Tools/tools_006_book_red.png"},
}

var _items: Array[DataModels.ItemData] = []
var _index: int = 0

var _overlay_root: Control
var _backdrop: ColorRect
var _modal_panel: PanelContainer
var _left_v: VBoxContainer
var _cat_icon: TextureRect
var _lbl_cat: Label
var _lbl_title: Label
var _lbl_rarity: Label
var _lbl_own: Label
var _item_art: TextureRect
var _art_frame: PanelContainer
var _armor_preview_box: VBoxContainer
var _armor_preview_tex: TextureRect
var _lbl_desc: Label
var _stats_vbox: VBoxContainer
var _lbl_counter: Label
var _btn_prev: Button
var _btn_next: Button
var _btn_action: Button
var _btn_close_foot: Button


func _init() -> void:
	layer = 115
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _ready() -> void:
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func _apply_responsive_layout() -> void:
	var vp := ResponsiveLayout.get_viewport_size(self)
	var aspect := vp.x / maxf(1.0, vp.y)
	# Keep ~78% x 82% at 16:9 (passes runtime modal_rect >= 900x500), center comfortably on ultrawide, maximize space on compact
	var target_w := minf(vp.x * 0.78, 1360.0) if aspect < 2.0 else minf(vp.x * 0.72, 1360.0)
	if vp.x < 1050.0:
		target_w = vp.x * 0.90
	var target_h := clampf(vp.y * 0.82, minf(420.0, vp.y * 0.90), 860.0)
	var half_w := target_w * 0.5
	var half_h := target_h * 0.5
	if is_instance_valid(_modal_panel):
		_modal_panel.anchor_left = 0.5
		_modal_panel.anchor_right = 0.5
		_modal_panel.anchor_top = 0.5
		_modal_panel.anchor_bottom = 0.5
		_modal_panel.offset_left = -half_w
		_modal_panel.offset_right = half_w
		_modal_panel.offset_top = -half_h
		_modal_panel.offset_bottom = half_h
	if is_instance_valid(_left_v):
		_left_v.custom_minimum_size = Vector2(clampf(target_w * 0.27, 200.0, 290.0), 0.0)
	if is_instance_valid(_art_frame):
		_art_frame.custom_minimum_size = Vector2(clampf(target_w * 0.25, 180.0, 270.0), clampf(target_h * 0.28, 120.0, 190.0))
	var nav_w := clampf(target_w * 0.13, 108.0, 146.0)
	if is_instance_valid(_btn_prev):
		_btn_prev.custom_minimum_size = Vector2(nav_w, 38.0)
	if is_instance_valid(_btn_next):
		_btn_next.custom_minimum_size = Vector2(nav_w, 38.0)
	if is_instance_valid(_btn_action):
		_btn_action.custom_minimum_size = Vector2(clampf(target_w * 0.21, 150.0, 220.0), 38.0)
	if is_instance_valid(_btn_close_foot):
		_btn_close_foot.custom_minimum_size = Vector2(clampf(target_w * 0.19, 140.0, 200.0), 38.0)


func _build_ui() -> void:
	_overlay_root = Control.new()
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay_root)

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.024, 0.045, 0.84)
	_overlay_root.add_child(_backdrop)

	# 78% width x 82% height responsive centered frame
	_modal_panel = PanelContainer.new()
	_modal_panel.anchor_left = 0.11
	_modal_panel.anchor_right = 0.89
	_modal_panel.anchor_top = 0.09
	_modal_panel.anchor_bottom = 0.91
	_modal_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_modal_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_overlay_root.add_child(_modal_panel)
	AnimatedPanel.apply(_modal_panel, UIAnimator.COL_GOLD, Color(0.055, 0.062, 0.095, 0.98))

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 12)
	_modal_panel.add_child(outer_v)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_cat_icon = TextureRect.new()
	_cat_icon.custom_minimum_size = Vector2(34, 34)
	_cat_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cat_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(_cat_icon)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	_lbl_cat = Label.new()
	_lbl_cat.add_theme_font_size_override("font_size", 11)
	_lbl_cat.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	title_v.add_child(_lbl_cat)

	_lbl_title = Label.new()
	_lbl_title.add_theme_font_size_override("font_size", 22)
	_lbl_title.add_theme_color_override("font_color", UIAnimator.COL_IVORY)
	title_v.add_child(_lbl_title)
	header.add_child(title_v)

	var badges_v := VBoxContainer.new()
	badges_v.alignment = BoxContainer.ALIGNMENT_CENTER
	badges_v.add_theme_constant_override("separation", 4)
	_lbl_rarity = Label.new()
	_lbl_rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_rarity.add_theme_font_size_override("font_size", 13)
	badges_v.add_child(_lbl_rarity)
	_lbl_own = Label.new()
	_lbl_own.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_own.add_theme_font_size_override("font_size", 12)
	badges_v.add_child(_lbl_own)
	header.add_child(badges_v)

	var btn_x := Button.new()
	btn_x.text = "CERRAR"
	btn_x.custom_minimum_size = Vector2(96, 36)
	AnimatedButton.apply(btn_x, AnimatedButton.VariantKind.DANGER)
	btn_x.pressed.connect(close_modal)
	header.add_child(btn_x)
	outer_v.add_child(header)

	var top_sep := HSeparator.new()
	outer_v.add_child(top_sep)

	# Body columns
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	outer_v.add_child(body)

	# Left showcase
	_left_v = VBoxContainer.new()
	_left_v.custom_minimum_size = Vector2(280, 0)
	_left_v.add_theme_constant_override("separation", 12)
	body.add_child(_left_v)

	_art_frame = PanelContainer.new()
	_art_frame.custom_minimum_size = Vector2(260, 176)
	var center_art := CenterContainer.new()
	_item_art = TextureRect.new()
	_item_art.custom_minimum_size = Vector2(128, 128)
	_item_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_item_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center_art.add_child(_item_art)
	_art_frame.add_child(center_art)
	_left_v.add_child(_art_frame)

	_armor_preview_box = VBoxContainer.new()
	_armor_preview_box.visible = false
	_armor_preview_box.add_theme_constant_override("separation", 4)
	var prev_lbl := Label.new()
	prev_lbl.text = "VISTA PREVIA CON VESTIMENTA (SIN EQUIPAR)"
	prev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev_lbl.add_theme_font_size_override("font_size", 10)
	prev_lbl.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	_armor_preview_box.add_child(prev_lbl)
	_armor_preview_tex = TextureRect.new()
	_armor_preview_tex.custom_minimum_size = Vector2(96, 96)
	_armor_preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_armor_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_armor_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_armor_preview_box.add_child(_armor_preview_tex)
	_left_v.add_child(_armor_preview_box)

	var desc_panel := PanelContainer.new()
	desc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	AnimatedPanel.apply(desc_panel, Color(0.42, 0.36, 0.24, 0.7), Color(0.04, 0.045, 0.075, 0.9))
	_lbl_desc = Label.new()
	_lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_desc.add_theme_font_size_override("font_size", 13)
	_lbl_desc.add_theme_color_override("font_color", Color(0.86, 0.85, 0.82))
	desc_panel.add_child(_lbl_desc)
	_left_v.add_child(desc_panel)

	# Right stats scroll area
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)

	_stats_vbox = VBoxContainer.new()
	_stats_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_stats_vbox)

	# Footer bar
	var foot_sep := HSeparator.new()
	outer_v.add_child(foot_sep)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	outer_v.add_child(footer)

	_btn_prev = Button.new()
	_btn_prev.text = "◀ ANTERIOR"
	_btn_prev.custom_minimum_size = Vector2(138, 40)
	AnimatedButton.apply(_btn_prev, AnimatedButton.VariantKind.NAV)
	_btn_prev.pressed.connect(_on_prev)
	footer.add_child(_btn_prev)

	_lbl_counter = Label.new()
	_lbl_counter.custom_minimum_size = Vector2(82, 0)
	_lbl_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_counter.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	footer.add_child(_lbl_counter)

	_btn_next = Button.new()
	_btn_next.text = "SIGUIENTE ▶"
	_btn_next.custom_minimum_size = Vector2(138, 40)
	AnimatedButton.apply(_btn_next, AnimatedButton.VariantKind.NAV)
	_btn_next.pressed.connect(_on_next)
	footer.add_child(_btn_next)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_btn_action = Button.new()
	_btn_action.custom_minimum_size = Vector2(210, 40)
	AnimatedButton.apply(_btn_action, AnimatedButton.VariantKind.PRIMARY)
	_btn_action.pressed.connect(_on_primary_action)
	footer.add_child(_btn_action)

	_btn_close_foot = Button.new()
	_btn_close_foot.text = "VOLVER AL INVENTARIO"
	_btn_close_foot.custom_minimum_size = Vector2(190, 40)
	AnimatedButton.apply(_btn_close_foot, AnimatedButton.VariantKind.SECONDARY)
	_btn_close_foot.pressed.connect(close_modal)
	footer.add_child(_btn_close_foot)


func open_items(items_list: Array[DataModels.ItemData], start_index: int = 0) -> void:
	_items = items_list.duplicate()
	if _items.is_empty():
		return
	_index = clampi(start_index, 0, _items.size() - 1)
	_render_current()
	visible = true
	AnimatedPopup.open(_overlay_root, _modal_panel)


func _audio() -> Node:
	return get_node_or_null("/root/AudioManager")


func _progression() -> Node:
	return get_node_or_null("/root/ProgressionManager")


func _notifications() -> Node:
	return get_node_or_null("/root/NotificationManager")


func close_modal() -> void:
	var am := _audio()
	if am != null:
		am.play_ui_click()
	visible = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close_modal()
	elif event.is_action_pressed(&"ui_right"):
		get_viewport().set_input_as_handled()
		_on_next()
	elif event.is_action_pressed(&"ui_left"):
		get_viewport().set_input_as_handled()
		_on_prev()


func _on_prev() -> void:
	if _items.size() <= 1:
		return
	var am := _audio()
	if am != null:
		am.play_ui_click()
	_index = (_index - 1 + _items.size()) % _items.size()
	_render_current()


func _on_next() -> void:
	if _items.size() <= 1:
		return
	var am := _audio()
	if am != null:
		am.play_ui_click()
	_index = (_index + 1) % _items.size()
	_render_current()


func _on_primary_action() -> void:
	if _items.is_empty():
		return
	var pm := _progression()
	var am := _audio()
	var nm := _notifications()
	if pm == null:
		return
	var it: DataModels.ItemData = _items[_index]
	var count := int(pm.get_item_count(it.id))
	if count <= 0:
		return
	if it.type in ["WEAPON", "ARMOR"]:
		var is_eq: bool = (it.id == str(pm.equipped_weapon_id) or it.id == str(pm.equipped_armor_id))
		if is_eq:
			pm.unequip_slot(it.type)
		else:
			pm.equip_item(it.id)
		if am != null:
			am.play_ui_click()
	elif it.type == "CONSUMABLE":
		var healed := int(pm.consume_item(it.id))
		if am != null:
			am.play_sfx("res://assets/audio/sound_effects/collect.wav")
		if nm != null:
			nm.post("Consumible usado", "Salud restaurada: +%d HP" % healed, 4)
	_render_current()
	inventory_action_performed.emit()


func get_current_item() -> DataModels.ItemData:
	if _items.is_empty():
		return null
	return _items[_index]


func _render_current() -> void:
	if _items.is_empty():
		return
	var it: DataModels.ItemData = _items[_index]
	var r_col: Color = RARITY_COLORS.get(it.rarity, UIAnimator.COL_GOLD)
	var cat_info: Dictionary = CATEGORY_META.get(it.type, CATEGORY_META["RELIC"])
	var pm := _progression()
	var count: int = int(pm.get_item_count(it.id)) if pm != null else 0
	var is_eq: bool = (pm != null and (it.id == str(pm.equipped_weapon_id) or it.id == str(pm.equipped_armor_id)))

	AnimatedPanel.apply(_modal_panel, r_col, Color(0.055, 0.062, 0.095, 0.98))
	AnimatedPanel.apply(_art_frame, r_col.darkened(0.25), Color(0.04, 0.046, 0.075, 0.95))

	if ResourceLoader.exists(str(cat_info["icon"])):
		_cat_icon.texture = load(str(cat_info["icon"]))
	_lbl_cat.text = str(cat_info["label"])
	_lbl_title.text = it.name
	_lbl_title.add_theme_color_override("font_color", r_col)
	_lbl_rarity.text = "RAREZA: %s" % str(RARITY_LABELS.get(it.rarity, it.rarity))
	_lbl_rarity.add_theme_color_override("font_color", r_col)
	if count > 0:
		_lbl_own.text = ("EQUIPADO ACTUALMENTE" if is_eq else "EN INVENTARIO: x%d" % count)
		_lbl_own.add_theme_color_override("font_color", Color(0.45, 0.94, 0.62) if is_eq else Color(0.75, 0.85, 0.96))
	else:
		_lbl_own.text = "NO POSEÍDO"
		_lbl_own.add_theme_color_override("font_color", Color(0.88, 0.42, 0.44))

	_item_art.texture = load(it.icon) if ResourceLoader.exists(it.icon) else null
	_lbl_desc.text = it.description

	# Live preview ONLY for Armor without mutating actual equipped gear
	_armor_preview_box.visible = (it.type == "ARMOR")
	if it.type == "ARMOR":
		var unarmed: bool = (pm == null or pm.get_equipped_weapon() == null)
		var sprite_path := "res://assets/images/characters/protagonist/unarmed/protagonist_unarmed_idle_0.png" if unarmed else "res://assets/images/characters/protagonist/protagonist_preview.png"
		if ResourceLoader.exists(sprite_path):
			_armor_preview_tex.texture = load(sprite_path)
		_armor_preview_tex.modulate = it.tint.lightened(0.20)

	for c in _stats_vbox.get_children():
		c.queue_free()

	match it.type:
		"WEAPON":
			_populate_weapon_details(it, is_eq, count)
		"ARMOR":
			_populate_armor_details(it, is_eq, count)
		"CONSUMABLE":
			_populate_consumable_details(it, count)
		_:
			_populate_relic_details(it, count)

	_btn_prev.disabled = (_items.size() <= 1)
	_btn_next.disabled = (_items.size() <= 1)
	_lbl_counter.text = "%d / %d" % [_index + 1, _items.size()]

	if it.type in ["WEAPON", "ARMOR"]:
		_btn_action.visible = true
		_btn_action.disabled = (count <= 0)
		_btn_action.text = "NO POSEÍDO" if count <= 0 else ("DESEQUIPAR" if is_eq else "EQUIPAR AHORA")
	elif it.type == "CONSUMABLE":
		_btn_action.visible = true
		_btn_action.disabled = (count <= 0)
		_btn_action.text = "AGOTADO" if count <= 0 else "USAR (+%d HP)" % it.heal_amount
	else:
		_btn_action.visible = false


func _add_section_header(title: String, col: Color = UIAnimator.COL_GOLD) -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	_stats_vbox.add_child(lbl)


func _add_stat_row(label_txt: String, value_txt: String, delta_val: int = 0, show_delta: bool = false, highlight_col: Color = Color(0.95, 0.91, 0.84)) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AnimatedPanel.apply(panel, Color(0.32, 0.28, 0.22, 0.55), Color(0.08, 0.088, 0.13, 0.90))
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 10)
	var lk := Label.new()
	lk.text = label_txt
	lk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lk.size_flags_stretch_ratio = 0.72
	lk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lk.add_theme_font_size_override("font_size", 13)
	lk.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	hb.add_child(lk)

	var lv := Label.new()
	lv.text = value_txt
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.size_flags_stretch_ratio = 1.28
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_theme_font_size_override("font_size", 14)
	lv.add_theme_color_override("font_color", highlight_col)
	hb.add_child(lv)

	if show_delta:
		var ld := Label.new()
		if delta_val > 0:
			ld.text = "(+%d MEJORA)" % delta_val
			ld.add_theme_color_override("font_color", Color(0.35, 0.94, 0.55))
		elif delta_val < 0:
			ld.text = "(%d MENOR)" % delta_val
			ld.add_theme_color_override("font_color", Color(0.96, 0.36, 0.40))
		else:
			ld.text = "(= IGUAL)"
			ld.add_theme_color_override("font_color", Color(0.66, 0.68, 0.74))
		ld.add_theme_font_size_override("font_size", 12)
		hb.add_child(ld)

	panel.add_child(hb)
	_stats_vbox.add_child(panel)


func _populate_weapon_details(it: DataModels.ItemData, is_eq: bool, count: int) -> void:
	var pm := _progression()
	var eq: DataModels.ItemData = pm.get_equipped_weapon() if pm != null else null
	var cmp := (eq != null and eq.id != it.id)
	var wm := get_node_or_null("/root/WeaponManager")
	var wd: WeaponData = wm.get_weapon(it.id) if wm != null else null

	_add_section_header("ATRIBUTOS Y COMPARATIVA DE ARMA")
	_add_stat_row("Daño Base", "+%d" % it.damage, it.damage - (eq.damage if cmp else it.damage), cmp)
	_add_stat_row("Defensa Adicional", "+%d" % it.defense, it.defense - (eq.defense if cmp else it.defense), cmp)
	_add_stat_row("Bonificación de Velocidad", "%+d" % it.speed_bonus, it.speed_bonus - (eq.speed_bonus if cmp else it.speed_bonus), cmp)

	if wd != null:
		_add_stat_row("Tipo de Arma", wd.weapon_type.to_upper())
		_add_stat_row("Mundo de Procedencia", wd.world_label, 0, false, UIAnimator.COL_GOLD)
		_add_stat_row("Velocidad de Ataque", "%.2fx" % wd.attack_speed)
		_add_stat_row("Alcance Efectivo", "%d px" % int(wd.attack_range))
		var rec: float = wd.primary_attack.cooldown if wd.primary_attack != null else 0.32
		_add_stat_row("Tiempo de Recuperación", "%.2f s" % rec)
		var atk_kind: String = str(wd.primary_attack.pattern) if wd.primary_attack != null else "MELEE_ARC"
		_add_stat_row("Tipo de Ataque", atk_kind)
		_add_stat_row("Combo Disponible", "%d golpes encadenados" % maxi(1, wd.combo_multipliers.size()))
		var st_eff: String = str(wd.primary_attack.status_effect) if wd.primary_attack != null else ""
		_add_stat_row("Efecto de Estado", st_eff.to_upper() if not st_eff.is_empty() else "Ninguno (Impacto puro)")

		_add_section_header("CONJUNTO DE MOVIMIENTOS REALES")
		if wd.primary_attack != null:
			_add_stat_row("Ataque Principal [Z]", "%s (x%.2f daño)" % [wd.primary_attack.display_name, wd.primary_attack.damage_mult])
		if wd.secondary_attack != null:
			_add_stat_row("Ataque Pesado [V]", "%s (x%.2f daño)" % [wd.secondary_attack.display_name, wd.secondary_attack.damage_mult])
		if wd.special_attack != null:
			_add_stat_row("Ataque Especial [X]", "%s (x%.2f daño)" % [wd.special_attack.display_name, wd.special_attack.damage_mult])

	_add_stat_row("Habilidad Particular", it.special_ability, 0, false, UIAnimator.COL_GOLD)
	_add_stat_row("Requisitos", "Desbloqueo en campaña o altar de mundo")
	_add_stat_row("Estado", "Equipada" if is_eq else ("En inventario (x%d)" % count if count > 0 else "No poseída"))


func _populate_armor_details(it: DataModels.ItemData, is_eq: bool, count: int) -> void:
	var pm := _progression()
	var eq: DataModels.ItemData = pm.get_equipped_armor() if pm != null else null
	var cmp := (eq != null and eq.id != it.id)
	var prot_pct := clampi(int(round(float(it.defense) * 1.15)), 5, 75)

	_add_section_header("PROTECCIÓN Y COMPARATIVA DE VESTIMENTA")
	_add_stat_row("Tipo de Vestimenta", "Armadura / Atuendo (%s)" % str(RARITY_LABELS.get(it.rarity, it.rarity)))
	_add_stat_row("Defensa Base", "+%d" % it.defense, it.defense - (eq.defense if cmp else it.defense), cmp)
	_add_stat_row("Resistencia Mitigada", "~%d%% reducción física/proyectil" % prot_pct)
	_add_stat_row("Bono de Daño", "+%d" % it.damage, it.damage - (eq.damage if cmp else it.damage), cmp)
	_add_stat_row("Bono de Movilidad", "%+d vel." % it.speed_bonus, it.speed_bonus - (eq.speed_bonus if cmp else it.speed_bonus), cmp)
	_add_stat_row("Protección Específica", it.special_ability, 0, false, UIAnimator.COL_GOLD)
	_add_stat_row("Requisitos", "Poseer en inventario para equipar")
	_add_stat_row("Estado de Equipamiento", "Equipada actualmente" if is_eq else ("Disponible (x%d)" % count if count > 0 else "No poseída"))


func _populate_consumable_details(it: DataModels.ItemData, count: int) -> void:
	_add_section_header("ESPECIFICACIONES DE CONSUMIBLE (UN SOLO USO)")
	_add_stat_row("Clasificación", "Objeto Consumible (no permanente)", 0, false, Color(0.45, 0.94, 0.65))
	_add_stat_row("Cantidad Disponible", "x%d unidades" % count)
	_add_stat_row("Salud Recuperada", "+%d HP" % it.heal_amount)
	var extra_energy := "Vida extra inmediata (+1)" if it.id == "elixir_loop_life" else "Estabilización vital rápida"
	_add_stat_row("Efecto / Energía", extra_energy)
	_add_stat_row("Duración del Efecto", "Aplicación instantánea")
	_add_stat_row("Tiempo de Reutilización", "1.20 s en combate")
	_add_stat_row("Efecto Especial", it.special_ability, 0, false, UIAnimator.COL_GOLD)
	_add_stat_row("Condiciones de Uso", "Requiere x1 en inventario; usar con [C] o botón inferior")


func _populate_relic_details(it: DataModels.ItemData, count: int) -> void:
	_add_section_header("IDENTIDAD ARCANA Y SINERGIAS")
	_add_stat_row("Naturaleza", str(CATEGORY_META.get(it.type, CATEGORY_META["RELIC"])["label"]), 0, false, Color(0.96, 0.56, 0.72))
	_add_stat_row("Descubrimiento", "Descubierta (x%d)" % count if count > 0 else "No descubierta aún")
	_add_stat_row("Activación", "Pasiva permanente al poseerla" if count > 0 else "Inactiva")
	_add_stat_row("Modificadores Pasivos", "Daño +%d | Defensa +%d | Vel +%d" % [it.damage, it.defense, it.speed_bonus])
	_add_stat_row("Efecto Especial", it.special_ability, 0, false, UIAnimator.COL_GOLD)

	var synergy := "Amplifica el dominio y progreso secreto de la campaña."
	if it.id.begins_with("relic_locket_"):
		synergy = "Reunir los 3 relicarios con los 4 aliados vivos revela «El Jardín de los Ausentes»."
	elif it.id == "key_rusty_mine":
		synergy = "Abre la puerta sellada de la Morgue en San Vesper hacia «El Sanatorio Subterráneo»."
	elif it.id == "relic_loop_breaker":
		synergy = "Requisito clave junto a los 4 jefes secretos para abrir «La Cámara del Bucle»."
	elif it.id == "relic_phantom_scalpel":
		synergy = "Trofeo médico de San Vesper que fortalece la ofensiva."
	elif it.id == "relic_frost_core":
		synergy = "Reliquia criogénica que refuerza la resistencia defensiva."
	_add_stat_row("Sinergia Narrativa", synergy)
	_add_stat_row("Requisitos", "Hallazgo en exploración o derrota de jefe")
