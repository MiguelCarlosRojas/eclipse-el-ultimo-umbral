extends Control

## Achievements showcase displaying all 20 achievements, categories, progress bars, and rewards.

const CATEGORY_LABELS := {
	"STORY": "Historia",
	"EXPLORATION": "Exploración",
	"COMBAT": "Combate",
	"SURVIVAL": "Supervivencia",
	"COLLECTIBLES": "Coleccionables",
	"SECRETS": "Secretos",
	"BOSSES": "Jefes",
	"SKILLS": "Habilidades",
	"ENDINGS": "Finales",
}

@onready var main_vbox: VBoxContainer = $MainVBox
@onready var lbl_title: Label = $MainVBox/Header/HeaderHBox/Title
@onready var btn_back: Button = $MainVBox/Header/HeaderHBox/BtnBack
@onready var grid: GridContainer = $MainVBox/Scroll/Grid


func _ready() -> void:
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		GameManager.change_scene(GameManager.SCENE_MENU)
	)
	StyledButton.apply(btn_back, StyledButton.VariantKind.NAV)
	UIAnimator.animate_panel_enter($MainVBox, Vector2(0.0, 16.0), 0.26)
	_build_achievements()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	ResponsiveLayout.apply_screen_frame(main_vbox, self, 1520.0)
	var usable_w := float(m["content_max_w"]) - 16.0
	if is_instance_valid(grid):
		grid.columns = ResponsiveLayout.compute_grid_columns(usable_w, 420.0, 12.0, 1, 3)


func _build_achievements() -> void:
	var unlocked_cnt := ProgressionManager.get_unlocked_achievements_count()
	lbl_title.text = "LOGROS Y HAZAÑAS (%d / %d)" % [unlocked_cnt, ProgressionManager.achievements.size()]

	for c in grid.get_children():
		c.queue_free()

	for a: DataModels.AchievementData in ProgressionManager.achievements:
		var st: Dictionary = ProgressionManager.achievement_states.get(a.id, {"progress": 0, "unlocked": false})
		var unlocked := bool(st.get("unlocked", false))
		var prog := int(st.get("progress", 0))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		AnimatedCard.apply(card, UIAnimator.COL_GOLD if unlocked else Color(0.28, 0.30, 0.38), unlocked, mini(ProgressionManager.achievements.find(a), 12))

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 10)
		var ic_path := "res://assets/icons/medieval/Materials/materials_022_coin.png" if unlocked else "res://assets/ui/gui_pack/icon/lock_off_regular.png"
		if ResourceLoader.exists(ic_path):
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(28, 28)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = load(ic_path)
			top_row.add_child(ic)

		var lbl_t := Label.new()
		lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cat_lbl := str(CATEGORY_LABELS.get(a.category, a.category))
		lbl_t.text = "%s [%s]" % [a.title, cat_lbl]
		lbl_t.add_theme_color_override("font_color", Color(0.96, 0.69, 0.16) if unlocked else Color(0.72, 0.78, 0.88))
		lbl_t.add_theme_font_size_override("font_size", 15)
		top_row.add_child(lbl_t)
		vbox.add_child(top_row)

		var lbl_d := Label.new()
		lbl_d.text = ("Logro secreto. Descúbrelo explorando el bucle." if (a.secret and not unlocked) else a.description) + "\nRecompensa: +%d XP | +%d Pts Habilidad" % [a.reward_exp, a.reward_points]
		lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_d.add_theme_font_size_override("font_size", 12)
		lbl_d.add_theme_color_override("font_color", Color(0.74, 0.80, 0.88))
		vbox.add_child(lbl_d)

		var bar := ProgressBar.new()
		bar.max_value = maxf(1.0, float(a.target))
		bar.value = float(prog)
		bar.custom_minimum_size = Vector2(0, 18)
		vbox.add_child(bar)

		var lbl_p := Label.new()
		lbl_p.text = "%d / %d%s" % [prog, a.target, "  ✓ COMPLETADO" if unlocked else ""]
		lbl_p.add_theme_font_size_override("font_size", 11)
		lbl_p.add_theme_color_override("font_color", Color(0.24, 0.90, 0.55) if unlocked else Color(0.55, 0.65, 0.78))
		vbox.add_child(lbl_p)

		card.add_child(vbox)
		grid.add_child(card)
