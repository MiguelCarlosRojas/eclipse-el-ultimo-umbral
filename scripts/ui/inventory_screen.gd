extends Control

## Redesigned RPG Inventory with Equipment Slots, Category Icons,
## Rarity Cards, Live Stat Preview, and Real Equip/Consume Behavior.

const RARITY_COLORS: Dictionary = {
	"COMMON": Color(0.72, 0.75, 0.80),
	"RARE": Color(0.25, 0.56, 0.95),
	"EPIC": Color(0.68, 0.30, 0.95),
	"LEGENDARY": Color(0.96, 0.67, 0.16),
	"SECRET": Color(0.94, 0.25, 0.36),
}

const RARITY_LABELS: Dictionary = {
	"COMMON": "Común",
	"RARE": "Raro",
	"EPIC": "Épico",
	"LEGENDARY": "Legendario",
	"SECRET": "Secreto",
}

signal close_requested

@onready var main_vbox: VBoxContainer = $MainVBox
@onready var equip_panel: PanelContainer = $MainVBox/BodyHBox/EquipPanel
@onready var btn_back: Button = $MainVBox/Header/HeaderHBox/BtnBack
@onready var lbl_weapon: Label = $MainVBox/BodyHBox/EquipPanel/EquipVBox/WeaponLabel
@onready var hero_preview: TextureRect = $MainVBox/BodyHBox/EquipPanel/EquipVBox/HeroPreview
@onready var lbl_armor: Label = $MainVBox/BodyHBox/EquipPanel/EquipVBox/ArmorLabel
@onready var lbl_stats: Label = $MainVBox/BodyHBox/EquipPanel/EquipVBox/StatsLabel
@onready var btn_unequip_weapon: Button = $MainVBox/BodyHBox/EquipPanel/EquipVBox/UnequipRow/BtnUnequipWeapon
@onready var btn_unequip_armor: Button = $MainVBox/BodyHBox/EquipPanel/EquipVBox/UnequipRow/BtnUnequipArmor
@onready var lbl_inspect: Label = $MainVBox/BodyHBox/EquipPanel/EquipVBox/InspectLabel
@onready var tabs: TabContainer = $MainVBox/BodyHBox/Tabs

var _slot_row: HBoxContainer = null
var _slot_weapon_icon: TextureRect = null
var _slot_armor_icon: TextureRect = null
var active_inspect_modal: ItemInspectModal = null
var _in_game_overlay: bool = false


func open_item_inspection(items_list: Array[DataModels.ItemData], start_idx: int = 0) -> ItemInspectModal:
	if is_instance_valid(active_inspect_modal):
		active_inspect_modal.queue_free()
	var modal := ItemInspectModal.new()
	add_child(modal)
	modal.inventory_action_performed.connect(_refresh_all)
	modal.open_items(items_list, start_idx)
	active_inspect_modal = modal
	var cur := modal.get_current_item()
	if cur != null:
		lbl_inspect.text = "Inspeccionando: %s (%s)" % [cur.name, cur.special_ability]
	return modal


func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_back.text = "PAUSA" if _in_game_overlay else "VOLVER AL MENÚ"
	btn_unequip_weapon.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		ProgressionManager.unequip_slot("WEAPON")
		_refresh_all()
	)
	btn_unequip_armor.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		ProgressionManager.unequip_slot("ARMOR")
		_refresh_all()
	)
	StyledButton.apply(btn_back, StyledButton.VariantKind.NAV)
	StyledButton.apply(btn_unequip_weapon, StyledButton.VariantKind.DANGER)
	StyledButton.apply(btn_unequip_armor, StyledButton.VariantKind.DANGER)
	AnimatedPanel.apply(equip_panel)
	UIAnimator.animate_panel_enter(main_vbox, Vector2(0.0, 16.0), 0.26)
	tabs.tab_changed.connect(func(_idx: int) -> void:
		var cur := tabs.get_current_tab_control()
		if cur != null:
			UIAnimator.animate_panel_enter(cur, Vector2(10.0, 0.0), 0.18)
	)
	_build_slot_badges()
	_setup_tab_icons()
	_refresh_all()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func setup_context(is_in_game_overlay: bool) -> void:
	_in_game_overlay = is_in_game_overlay
	if is_instance_valid(btn_back):
		btn_back.text = "PAUSA" if is_in_game_overlay else "VOLVER AL MENÚ"


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	ResponsiveLayout.apply_screen_frame(main_vbox, self, 1540.0)
	var usable_w := minf(vp.x - float(m["margin_x"]) * 2.0, 1540.0)
	var equip_w := clampf(usable_w * 0.25, 250.0, 350.0)
	if is_instance_valid(equip_panel):
		equip_panel.custom_minimum_size = Vector2(equip_w, 0.0)
	if is_instance_valid(hero_preview):
		hero_preview.custom_minimum_size = Vector2(clampf(equip_w * 0.48, 100.0, 148.0), clampf(vp.y * 0.21, 104.0, 164.0))
	var right_w := maxf(260.0, usable_w - equip_w - 30.0)
	var cols := ResponsiveLayout.compute_grid_columns(right_w, 340.0, 12.0, 1, 3)
	for child in tabs.get_children():
		if child is ScrollContainer:
			(child as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var grid := child.get_node_or_null("Grid") as GridContainer
		if grid != null:
			grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.columns = cols


func _on_back_pressed() -> void:
	AudioManager.play_ui_click()
	SaveManager.save_game()
	if _in_game_overlay:
		close_requested.emit()
	else:
		GameManager.return_to_previous_or_menu()


func _unhandled_input(event: InputEvent) -> void:
	if _in_game_overlay and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _build_slot_badges() -> void:
	var eq_vbox := $MainVBox/BodyHBox/EquipPanel/EquipVBox as VBoxContainer
	_slot_row = HBoxContainer.new()
	_slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_row.add_theme_constant_override("separation", 14)

	for pair in [["ARMA", true], ["ARMADURA", false]]:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(96, 74)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(38, 38)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(tr)
		var lb := Label.new()
		lb.text = str(pair[0])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 10)
		lb.add_theme_color_override("font_color", Color(0.75, 0.84, 0.96))
		vb.add_child(lb)
		card.add_child(vb)
		_slot_row.add_child(card)
		if bool(pair[1]):
			_slot_weapon_icon = tr
		else:
			_slot_armor_icon = tr

	eq_vbox.add_child(_slot_row)
	eq_vbox.move_child(_slot_row, 2)


func _setup_tab_icons() -> void:
	tabs.add_theme_font_size_override("font_size", 13)
	var icons := [
		"res://assets/icons/medieval/Weapons/weapons_001_sword.png",
		"res://assets/icons/medieval/Armor/armor_009_armor_chest.png",
		"res://assets/icons/medieval/Potions/potion_002_small_red.png",
		"res://assets/icons/medieval/Chests/chest_006_gold_open.png",
		"res://assets/icons/medieval/Tools/tools_006_book_red.png",
	]
	for i in range(mini(icons.size(), tabs.get_tab_count())):
		if ResourceLoader.exists(icons[i]):
			tabs.set_tab_icon(i, load(icons[i]))
			tabs.set_tab_icon_max_width(i, 20)


func _refresh_all() -> void:
	var ch := NarrativeManager.get_playable_character(SaveManager.selected_character_id)
	var eq_w := ProgressionManager.get_equipped_weapon()
	var eq_a := ProgressionManager.get_equipped_armor()
	var unarmed_path := "res://assets/images/characters/protagonist/unarmed/protagonist_unarmed_idle_0.png"
	var sprite_path := unarmed_path if (eq_w == null and ResourceLoader.exists(unarmed_path)) else str(ch.get("preview_sprite", "res://assets/images/characters/protagonist/protagonist_preview.png"))
	if ResourceLoader.exists(sprite_path):
		hero_preview.texture = load(sprite_path)
	hero_preview.modulate = eq_a.tint.lightened(0.2) if eq_a != null else Color.WHITE

	if _slot_weapon_icon != null:
		_slot_weapon_icon.texture = load(eq_w.icon) if (eq_w != null and ResourceLoader.exists(eq_w.icon)) else null
	if _slot_armor_icon != null:
		_slot_armor_icon.texture = load(eq_a.icon) if (eq_a != null and ResourceLoader.exists(eq_a.icon)) else null

	lbl_weapon.text = "Arma: %s" % (eq_w.name if eq_w != null else "Ninguna")
	lbl_armor.text = "Vestimenta: %s" % (eq_a.name if eq_a != null else "Ninguna")
	lbl_stats.text = "Daño Total: %d\nDefensa Total: %d\nVelocidad Extra: +%d" % [
		ProgressionManager.get_total_damage(),
		ProgressionManager.get_total_defense(),
		int(ProgressionManager.get_total_speed_bonus()),
	]

	_populate_tab(tabs.get_child(0), ["WEAPON"])
	_populate_tab(tabs.get_child(1), ["ARMOR"])
	_populate_tab(tabs.get_child(2), ["CONSUMABLE"])
	_populate_tab(tabs.get_child(3), ["KEY", "RELIC", "SPECIAL"])
	_populate_notes_tab(tabs.get_child(4))
	# Gate Weapons tab visibility when weapons not discovered yet in active campaign
	var weap_unlocked := UnlockManager.is_unlocked("weapons") or not ProgressionManager.equipped_weapon_id.is_empty()
	tabs.set_tab_hidden(0, not weap_unlocked)
	if not weap_unlocked and tabs.current_tab == 0:
		tabs.current_tab = 1


func _populate_tab(scroll_node: Node, allowed_types: Array[String]) -> void:
	var grid := scroll_node.get_node("Grid") as GridContainer
	for c in grid.get_children():
		c.queue_free()

	var card_idx := 0
	var tab_items: Array[DataModels.ItemData] = []
	for item_id: String in ProgressionManager.item_order:
		var count := ProgressionManager.get_item_count(item_id)
		if count <= 0:
			continue
		var it: DataModels.ItemData = ProgressionManager.items_by_id[item_id]
		if not (it.type in allowed_types):
			continue
		tab_items.append(it)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(236, 174)
		var r_col: Color = RARITY_COLORS.get(it.rarity, Color.WHITE)
		var is_eq := (it.id == ProgressionManager.equipped_weapon_id or it.id == ProgressionManager.equipped_armor_id)
		AnimatedCard.apply(card, r_col, is_eq, mini(card_idx, 10))
		card_idx += 1

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		var icon_frame := PanelContainer.new()
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(44, 44)
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if ResourceLoader.exists(it.icon):
			tex.texture = load(it.icon)
		icon_frame.add_child(tex)
		top.add_child(icon_frame)

		var title_box := VBoxContainer.new()
		title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lbl_name := Label.new()
		lbl_name.text = "%s%s" % [it.name, " (x%d)" % count if count > 1 else ""]
		lbl_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_name.add_theme_color_override("font_color", r_col)
		lbl_name.add_theme_font_size_override("font_size", 14)
		title_box.add_child(lbl_name)

		var lbl_rar := Label.new()
		var extra_w := ""
		if it.type == "WEAPON" and has_node("/root/WeaponManager"):
			var wd := WeaponManager.get_weapon(it.id)
			if wd != null:
				extra_w = " • %s" % wd.world_label
		lbl_rar.text = "%s • %s%s" % [str(RARITY_LABELS.get(it.rarity, it.rarity)), it.special_ability, extra_w]
		lbl_rar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_rar.add_theme_font_size_override("font_size", 11)
		lbl_rar.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
		title_box.add_child(lbl_rar)
		top.add_child(title_box)
		vbox.add_child(top)

		var lbl_desc := Label.new()
		lbl_desc.text = it.description
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 12)
		lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(lbl_desc)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		var btn_inspect := Button.new()
		btn_inspect.text = "INSPECCIONAR"
		StyledButton.apply(btn_inspect, StyledButton.VariantKind.SECONDARY)
		var captured_idx := tab_items.size() - 1
		btn_inspect.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			open_item_inspection(tab_items, captured_idx)
		)
		btn_row.add_child(btn_inspect)

		if it.type in ["WEAPON", "ARMOR"]:
			var btn_eq := Button.new()
			btn_eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_eq.text = "EQUIPADO ✓" if is_eq else "EQUIPAR"
			btn_eq.disabled = is_eq
			StyledButton.apply(btn_eq, StyledButton.VariantKind.PRIMARY if not is_eq else StyledButton.VariantKind.SECONDARY)
			btn_eq.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				ProgressionManager.equip_item(it.id)
				_refresh_all()
			)
			btn_row.add_child(btn_eq)
		elif it.type == "CONSUMABLE":
			var btn_use := Button.new()
			btn_use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_use.text = "USAR (+%d HP)" % it.heal_amount
			StyledButton.apply(btn_use, StyledButton.VariantKind.PRIMARY)
			btn_use.pressed.connect(func() -> void:
				var healed := ProgressionManager.consume_item(it.id)
				AudioManager.play_sfx("res://assets/audio/sound_effects/collect.wav")
				NotificationManager.post("Consumible usado", "Salud potencial restaurada: +%d HP" % healed, NotificationManager.Category.HEALTH)
				_refresh_all()
			)
			btn_row.add_child(btn_use)

		vbox.add_child(btn_row)
		card.add_child(vbox)
		grid.add_child(card)


func _populate_notes_tab(scroll_node: Node) -> void:
	var grid := scroll_node.get_node("Grid") as GridContainer
	for c in grid.get_children():
		c.queue_free()

	for n: Dictionary in NarrativeManager.notes_data:
		var discovered := NarrativeManager.is_note_discovered(str(n["id"]))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(240, 140)
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var np := "res://assets/icons/medieval/Tools/tools_010_scroll_red.png" if discovered else "res://assets/ui/gui_pack/icon/lock_off_regular.png"
		if ResourceLoader.exists(np):
			ic.texture = load(np)
		hbox.add_child(ic)

		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lbl_t := Label.new()
		lbl_t.text = str(n["title"]) if discovered else "Documento Oculto [No descubierto]"
		lbl_t.add_theme_color_override("font_color", Color(0.96, 0.69, 0.16) if discovered else Color(0.5, 0.55, 0.65))
		vbox.add_child(lbl_t)

		var lbl_c := Label.new()
		lbl_c.text = ("%s — %s\n%s" % [str(n["author"]), str(n["location"]), str(n["content"])]) if discovered else "Explora las zonas secretas de %s para encontrar esta nota." % str(n["location"])
		lbl_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_c.add_theme_font_size_override("font_size", 12)
		vbox.add_child(lbl_c)
		hbox.add_child(vbox)
		card.add_child(hbox)
		grid.add_child(card)
