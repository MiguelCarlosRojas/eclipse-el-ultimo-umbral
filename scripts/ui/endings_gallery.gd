extends Control

## Endings Gallery displaying all 4 narrative endings, live EndingEvaluator diagnostics,
## deterministic baby epilogue record, and cinematic playback.

const ENDING_COLORS := {
	"GOOD_ENDING": Color(0.28, 0.63, 1.0),
	"TRAGIC_ENDING": Color(0.95, 0.32, 0.36),
	"PERFECT_ENDING": Color(0.96, 0.69, 0.16),
	"LOOP_ENDING": Color(0.68, 0.36, 0.96),
}

@onready var main_vbox: VBoxContainer = $MainVBox
@onready var btn_eval: Button = $MainVBox/Header/HeaderHBox/BtnEvaluate
@onready var btn_back: Button = $MainVBox/Header/HeaderHBox/BtnBack
@onready var grid: GridContainer = $MainVBox/Scroll/Grid
@onready var eval_dialog: AcceptDialog = $EvalDialog


func _ready() -> void:
	if NarrativeManager.unlocked_endings.is_empty() or not UnlockManager.is_unlocked("endings_gallery"):
		NotificationManager.post("Galería Bloqueada", "Completa tu primer final para desbloquear la Galería de Finales.", NotificationManager.Category.NARRATIVE)
		GameManager.call_deferred("change_scene", GameManager.SCENE_MENU)
		return
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		GameManager.change_scene(GameManager.SCENE_MENU)
	)
	btn_eval.pressed.connect(_on_evaluate_pressed)
	StyledButton.apply(btn_eval, StyledButton.VariantKind.SECONDARY)
	StyledButton.apply(btn_back, StyledButton.VariantKind.NAV)
	UIAnimator.animate_panel_enter($MainVBox, Vector2(0.0, 16.0), 0.26)
	_build_gallery()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	ResponsiveLayout.apply_screen_frame(main_vbox, self, 1480.0)
	if is_instance_valid(grid):
		var usable_w := float(m["content_max_w"]) - 16.0
		grid.columns = ResponsiveLayout.compute_grid_columns(usable_w, 460.0, 16.0, 1, 2)
	ResponsiveLayout.fit_dialog(eval_dialog, self, 0.56, 620.0, 0.46, 360.0)


func _build_gallery() -> void:
	for c in grid.get_children():
		c.queue_free()

	for ed: DataModels.EndingData in NarrativeManager.endings_data:
		var unlocked := NarrativeManager.is_ending_unlocked(ed.id)
		var rec: Dictionary = NarrativeManager.unlocked_endings.get(ed.id, {})
		var accent: Color = ENDING_COLORS.get(ed.id, Color.WHITE) if unlocked else Color(0.32, 0.28, 0.36)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		AnimatedCard.apply(card, accent, unlocked, 0)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 8)

		var lbl_cat := Label.new()
		lbl_cat.text = ("%s  •  DESBLOQUEADO ✓" % ed.category.to_upper()) if unlocked else "DESCUBRIMIENTO PENDIENTE"
		lbl_cat.add_theme_color_override("font_color", accent if unlocked else Color(0.55, 0.54, 0.62))
		lbl_cat.add_theme_font_size_override("font_size", 12)
		vbox.add_child(lbl_cat)

		var lbl_title := Label.new()
		lbl_title.text = ed.title if unlocked else "Final Desconocido"
		lbl_title.add_theme_font_size_override("font_size", 20)
		lbl_title.add_theme_color_override("font_color", Color(0.95, 0.91, 0.84) if unlocked else Color(0.62, 0.60, 0.68))
		vbox.add_child(lbl_title)

		var extra := ""
		if unlocked and ed.id == "PERFECT_ENDING" and not str(rec.get("baby_gender", "")).is_empty():
			extra = "\n\n★ Epílogo familiar guardado: Elena y el protagonista esperan: %s" % str(rec["baby_gender"])

		var lbl_desc := Label.new()
		lbl_desc.text = (ed.description + extra) if unlocked else "Completa nuevas decisiones e hitos en la campaña para revelar este desenlace."
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lbl_desc.add_theme_color_override("font_color", Color(0.84, 0.80, 0.74) if unlocked else Color(0.54, 0.52, 0.60))
		vbox.add_child(lbl_desc)

		var btn_play := Button.new()
		btn_play.text = "REPRODUCIR CINEMÁTICA" if unlocked else "POR DESCUBRIR"
		btn_play.disabled = not unlocked
		StyledButton.apply(btn_play, StyledButton.VariantKind.PRIMARY if unlocked else StyledButton.VariantKind.SECONDARY)
		btn_play.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			GameManager.play_cutscene(ed.cutscene_id, GameManager.SCENE_ENDINGS)
		)
		vbox.add_child(btn_play)

		card.add_child(vbox)
		grid.add_child(card)


func _on_evaluate_pressed() -> void:
	var res := NarrativeManager.evaluate_ending(false)
	var eid := str(res["type"])
	var ed: DataModels.EndingData = NarrativeManager.endings_by_id.get(eid, null)
	var title := ed.title if ed != null else eid
	var desc := ed.description if ed != null else ""

	var msg := "Destino proyectado según tu estado actual:\n\n"
	msg += "• Final: %s\n• %s\n\n" % [title, desc]
	msg += "Estado de Campaña:\n"
	msg += "- Niveles principales: %d / 200 | Secretos: %d / 25\n" % [ProgressionManager.get_completed_main_level_count(), ProgressionManager.get_completed_secret_level_count()]
	msg += "- Jefes derrotados: %d / 15 | Habilidades: %d / %d\n" % [ProgressionManager.defeated_bosses.size(), ProgressionManager.unlocked_skills.size(), ProgressionManager.skills.size()]
	msg += "- Aliados vivos: %d / 4 | Elena: %s | Doña Carmen: %s" % [
		NarrativeManager.get_alive_allies_count(),
		"Rescatada y viva" if (NarrativeManager.partner_rescued and NarrativeManager.partner_alive) else ("Viva (sin rescatar)" if NarrativeManager.partner_alive else "Caída"),
		"Rescatada y viva" if (NarrativeManager.mother_rescued and NarrativeManager.mother_alive) else ("Viva (sin rescatar)" if NarrativeManager.mother_alive else "Caída"),
	]
	if eid == "PERFECT_ENDING":
		msg += "\n\n★ Epílogo Poscréditos: %s" % str(res.get("baby_gender", ""))

	eval_dialog.dialog_text = msg
	eval_dialog.popup_centered()
