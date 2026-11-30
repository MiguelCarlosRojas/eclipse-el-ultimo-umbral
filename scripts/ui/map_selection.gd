extends Control

## Redesigned World Atlas showing biome artwork, building landmarks,
## boss preview & rewards, unlock status, and all 225 playable levels.

const BIOME_BUILDINGS := {
	"forest": "res://assets/buildings/House/house_2_green.png",
	"tides": "res://assets/buildings/House/house_1_blue.png",
	"mines": "res://assets/buildings/Tower/tower_yellow.png",
	"hospital": "res://assets/buildings/House/house_1_green.png",
	"crimson": "res://assets/buildings/Castle/castle_red.png",
	"graveyard": "res://assets/buildings/Tower/tower_blue.png",
	"cathedral": "res://assets/buildings/Castle/castle_yellow.png",
	"ice": "res://assets/buildings/Castle/castle_blue.png",
	"ruins": "res://assets/buildings/House/house_2_red.png",
	"citadel": "res://assets/buildings/Castle/castle_red.png",
	"archive": "res://assets/buildings/Tower/tower_blue.png",
	"sanatorium": "res://assets/buildings/House/house_1_red.png",
	"train": "res://assets/buildings/Bridge/bridge_3x1.png",
	"garden": "res://assets/buildings/House/house_2_blue.png",
	"cosmic": "res://assets/buildings/building_all.png",
}

@onready var main_vbox: VBoxContainer = $MainVBox
@onready var maps_panel: PanelContainer = $MainVBox/BodyHBox/MapsPanel
@onready var hero_banner_card: PanelContainer = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard
@onready var levels_scroll: ScrollContainer = $MainVBox/BodyHBox/LevelsPanel/LevelsScroll
@onready var lbl_header_title: Label = $MainVBox/Header/HeaderHBox/Title
@onready var maps_list: VBoxContainer = $MainVBox/BodyHBox/MapsPanel/MapsScroll/MapsList
@onready var map_bg_preview: TextureRect = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/MapBgPreview
@onready var building_thumb: TextureRect = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/BuildingThumb
@onready var lbl_map_title: Label = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/MapBanner/MapTitle
@onready var lbl_map_desc: Label = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/MapBanner/MapDesc
@onready var lbl_map_boss: Label = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/MapBanner/MapBoss
@onready var map_progress: ProgressBar = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/MapBanner/MapProgress
@onready var boss_preview: TextureRect = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/BossCard/BossPreview
@onready var reward_label: Label = $MainVBox/BodyHBox/LevelsPanel/HeroBannerCard/BannerClip/BannerHBox/BossCard/RewardLabel
@onready var levels_grid: GridContainer = $MainVBox/BodyHBox/LevelsPanel/LevelsScroll/LevelsGrid
@onready var btn_back: Button = $MainVBox/Header/HeaderHBox/BtnBack

var _selected_map_id: String = "map_1"
var _map_buttons: Dictionary = {}


func _ready() -> void:
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		AnimatedPanel.dismiss($MainVBox, Vector2(0.0, 14.0), 0.14)
		GameManager.change_scene(GameManager.SCENE_MENU)
	)
	AnimatedButton.apply(btn_back, AnimatedButton.VariantKind.NAV)
	AnimatedPanel.apply($MainVBox/BodyHBox/MapsPanel)
	AnimatedPanel.apply($MainVBox/BodyHBox/LevelsPanel/HeroBannerCard)
	UIAnimator.animate_panel_enter($MainVBox, Vector2(0.0, 16.0), 0.28)
	ProgressionManager.maps_changed.connect(_refresh_after_map_change)
	_build_map_list()
	_select_map("map_1")
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	ResponsiveLayout.apply_screen_frame(main_vbox, self, 1560.0)
	var usable_w := minf(vp.x - float(m["margin_x"]) * 2.0, 1560.0)
	var sidebar_w := clampf(usable_w * 0.27, 260.0, 410.0)
	if is_instance_valid(maps_panel):
		maps_panel.custom_minimum_size = Vector2(sidebar_w, 0.0)
	if is_instance_valid(hero_banner_card):
		hero_banner_card.custom_minimum_size = Vector2(0.0, clampf(vp.y * 0.26, 156.0, 212.0))
	var thumb_sz := clampf(vp.y * 0.16, 84.0, 128.0)
	if is_instance_valid(building_thumb):
		building_thumb.custom_minimum_size = Vector2(thumb_sz, thumb_sz)
	if is_instance_valid(boss_preview):
		boss_preview.custom_minimum_size = Vector2(thumb_sz * 0.92, thumb_sz * 0.92)
	var right_w := maxf(260.0, usable_w - sidebar_w - 28.0)
	var cols := ResponsiveLayout.compute_grid_columns(right_w, 195.0, 10.0, 2, 6)
	if is_instance_valid(levels_grid):
		levels_grid.columns = cols


func _refresh_after_map_change() -> void:
	_build_map_list()
	var m: DataModels.MapData = ProgressionManager.maps_by_id.get(_selected_map_id, null)
	if m != null and m.secret and not ProgressionManager.is_secret_map_discovered(m.id):
		_selected_map_id = "map_1"
	_select_map(_selected_map_id)


func _build_map_list() -> void:
	for child in maps_list.get_children():
		child.queue_free()
	_map_buttons.clear()

	var discovered_secrets := ProgressionManager.get_discovered_secret_maps_count()
	if discovered_secrets > 0:
		lbl_header_title.text = "ATLAS DEL MUNDO: 10 REINOS + %d SECRETO%s DESCUBIERTO%s" % [
			discovered_secrets,
			"S" if discovered_secrets > 1 else "",
			"S" if discovered_secrets > 1 else "",
		]
	else:
		lbl_header_title.text = "ATLAS DEL MUNDO: 10 REINOS PRINCIPALES"

	for m in ProgressionManager.maps:
		# Strictly hide secret maps until genuinely discovered! No silhouettes or placeholders.
		if m.secret and not ProgressionManager.is_secret_map_discovered(m.id):
			continue
		var unlocked := ProgressionManager.is_map_unlocked(m.id)
		var st: Dictionary = ProgressionManager.map_states.get(m.id, {})
		var done := int(st.get("completed_levels", 0))
		var pct := int(round(float(done) / float(maxi(1, m.total_levels)) * 100.0))

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 56)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_size_override("font_size", 13)
		var lock_icon := "res://assets/ui/gui_pack/icon/lock_on_regular.png" if unlocked else "res://assets/ui/gui_pack/icon/lock_off_regular.png"
		if ResourceLoader.exists(lock_icon):
			btn.icon = load(lock_icon)
			btn.expand_icon = true
		var prefix := "★ SECRETO: " if m.secret else "%d. " % m.number
		var status_txt := " • %d/%d (%d%%)" % [done, m.total_levels, pct] if unlocked else " • Bloqueado"
		btn.text = prefix + m.name + "\n   " + status_txt.strip_edges()
		StyledButton.apply(btn, StyledButton.VariantKind.NAV if unlocked else StyledButton.VariantKind.SECONDARY)
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_select_map(m.id)
		)
		maps_list.add_child(btn)
		_map_buttons[m.id] = btn


func _select_map(map_id: String) -> void:
	_selected_map_id = map_id
	var m: DataModels.MapData = ProgressionManager.maps_by_id.get(map_id, null)
	if m == null:
		return

	var unlocked := ProgressionManager.is_map_unlocked(m.id)
	var done := int(ProgressionManager.map_states.get(m.id, {}).get("completed_levels", 0))
	var pct := int(round(float(done) / float(maxi(1, m.total_levels)) * 100.0))

	if ResourceLoader.exists(m.background):
		map_bg_preview.texture = load(m.background)
	var bldg_path := str(BIOME_BUILDINGS.get(m.biome, "res://assets/buildings/Castle/castle_red.png"))
	if ResourceLoader.exists(bldg_path):
		building_thumb.texture = load(bldg_path)

	lbl_map_title.text = ("%s%s" % ["MAPA SECRETO: " if m.secret else "MAPA %d: " % m.number, m.name])
	lbl_map_desc.text = "%s\nAmbientación: %s  |  Progreso: %d / %d (%d%%)" % [m.description, m.theme, done, m.total_levels, pct]
	lbl_map_boss.text = "Jefe: %s  |  Requisito: %s  |  Estado: %s" % [
		m.boss_name,
		m.unlock_condition,
		"✓ Desbloqueado" if unlocked else "🔒 Bloqueado",
	]
	map_progress.max_value = maxf(1.0, float(m.total_levels))
	map_progress.value = float(done)

	var bdata: DataModels.BossData = ProgressionManager.bosses_by_id.get(m.boss_id, null)
	if bdata != null:
		if ResourceLoader.exists(bdata.sprite):
			boss_preview.texture = load(bdata.sprite)
		var reward_item: DataModels.ItemData = ProgressionManager.items_by_id.get(bdata.reward_item_id, null)
		reward_label.text = "Botín: %s\n+%d XP" % [reward_item.name if reward_item != null else bdata.reward_item_id, bdata.reward_exp]

	for child in levels_grid.get_children():
		child.queue_free()

	UIAnimator.animate_panel_enter($MainVBox/BodyHBox/LevelsPanel/HeroBannerCard, Vector2(14.0, 0.0), 0.22)
	for mid_key: String in _map_buttons.keys():
		AnimatedButton.set_selected(_map_buttons[mid_key], mid_key == map_id)

	var map_levels: Array = ProgressionManager.levels_by_map.get(map_id, [])
	var card_idx := 0
	for lvl: DataModels.LevelData in map_levels:
		var lst := ProgressionManager.get_level_state(lvl.id)
		var state_str := str(lst.get("state", "LOCKED"))
		var stars := int(lst.get("stars", 0))
		var lvl_unlocked := unlocked and state_str != "LOCKED"

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(164, 132)
		AnimatedCard.apply(card, UIAnimator.COL_CRIMSON if lvl.boss_level else (UIAnimator.COL_GOLD if lvl_unlocked else Color(0.28, 0.28, 0.34)), lvl_unlocked, mini(card_idx, 12))
		card_idx += 1
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)

		var lbl_title := Label.new()
		lbl_title.text = "Nivel %d%s" % [lvl.level_number, " ⚔ JEFE" if lvl.boss_level else ""]
		lbl_title.add_theme_font_size_override("font_size", 15)
		lbl_title.add_theme_color_override("font_color", Color(0.95, 0.38, 0.42) if lvl.boss_level else Color(0.96, 0.97, 1.0))
		vbox.add_child(lbl_title)

		var lbl_sub := Label.new()
		lbl_sub.text = lvl.layout_preset.replace("_", " ").capitalize() + (" • Secreto" if lvl.has_secret_room else "")
		lbl_sub.add_theme_font_size_override("font_size", 11)
		lbl_sub.add_theme_color_override("font_color", Color(0.68, 0.76, 0.88))
		vbox.add_child(lbl_sub)

		var lbl_stars := Label.new()
		lbl_stars.text = "★".repeat(stars) + "☆".repeat(3 - stars)
		lbl_stars.add_theme_color_override("font_color", Color(0.96, 0.69, 0.16))
		vbox.add_child(lbl_stars)

		var btn_play := Button.new()
		btn_play.text = "JUGAR" if lvl_unlocked else "BLOQUEADO"
		btn_play.disabled = not lvl_unlocked
		var bicon := "res://assets/icons/medieval/Weapons/weapons_001_sword.png" if lvl_unlocked else "res://assets/ui/gui_pack/icon/lock_off_regular.png"
		StyledButton.apply(btn_play, StyledButton.VariantKind.PRIMARY if lvl_unlocked else StyledButton.VariantKind.SECONDARY, bicon)
		btn_play.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			GameManager.start_level(lvl)
		)
		vbox.add_child(btn_play)

		card.add_child(vbox)
		levels_grid.add_child(card)