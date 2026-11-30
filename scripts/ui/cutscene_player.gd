extends Control

## Cinematic Cutscene Player with letterbox framing, dynamic backgrounds,
## speaker emotion badges, baby epilogue reveal for Perfect Ending, and skip/next controls.

@onready var bg_texture: TextureRect = $BgTexture
@onready var top_bar: MarginContainer = $TopBar
@onready var dialogue_margin: MarginContainer = $DialogueMargin
@onready var speaker_box: VBoxContainer = $DialogueMargin/DialoguePanel/HBox/SpeakerBox
@onready var lbl_title: Label = $TopBar/TopHBox/TitleLabel
@onready var btn_skip: Button = $TopBar/TopHBox/BtnSkip
@onready var portrait_tex: TextureRect = $DialogueMargin/DialoguePanel/HBox/SpeakerBox/PortraitTexture
@onready var lbl_speaker: Label = $DialogueMargin/DialoguePanel/HBox/SpeakerBox/SpeakerLabel
@onready var lbl_emotion: Label = $DialogueMargin/DialoguePanel/HBox/SpeakerBox/EmotionLabel
@onready var lbl_text: Label = $DialogueMargin/DialoguePanel/HBox/TextLabel
@onready var btn_next: Button = $DialogueMargin/DialoguePanel/HBox/BtnNext

var _cutscene: DataModels.DialogueData = null
var _line_idx: int = 0
var _extra_lines: Array[Dictionary] = []


func _ready() -> void:
	btn_skip.pressed.connect(_finish_cutscene)
	btn_next.pressed.connect(_advance)
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)

	var cid := GameManager.pending_cutscene_id
	_cutscene = NarrativeManager.cutscenes.get(cid, null)
	if _cutscene == null:
		_finish_cutscene()
		return

	lbl_title.text = _cutscene.title
	if ResourceLoader.exists(_cutscene.background):
		bg_texture.texture = load(_cutscene.background)
	if not _cutscene.music.is_empty():
		AudioManager.play_music(_cutscene.music, 0.5)

	_extra_lines = _cutscene.lines.duplicate()
	if cid == "ending_perfect":
		var rec: Dictionary = NarrativeManager.unlocked_endings.get("PERFECT_ENDING", {})
		var baby := str(rec.get("baby_gender", "Niña (Victoria)"))
		_extra_lines.append({
			"speaker": "Epílogo Familiar",
			"text": "Meses más tarde, Elena y el protagonista reciben con lágrimas de alegría a su bebé: %s. El ciclo ha terminado para siempre." % baby,
			"emotion": "JOY",
		})

	_show_line()


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	var side_pad := maxf(28.0, (vp.x - minf(vp.x * 0.94, 1260.0)) * 0.5)
	if is_instance_valid(top_bar):
		top_bar.add_theme_constant_override("margin_left", int(side_pad))
		top_bar.add_theme_constant_override("margin_right", int(side_pad))
	if is_instance_valid(dialogue_margin):
		dialogue_margin.offset_top = -clampf(vp.y * 0.25, 164.0, 224.0)
		dialogue_margin.add_theme_constant_override("margin_left", int(side_pad))
		dialogue_margin.add_theme_constant_override("margin_right", int(side_pad))
		dialogue_margin.add_theme_constant_override("margin_bottom", int(clampf(vp.y * 0.032, 16.0, 34.0)))
	if is_instance_valid(speaker_box):
		speaker_box.custom_minimum_size = Vector2(clampf(vp.x * 0.16, 150.0, 220.0), 0.0)
	if is_instance_valid(btn_next):
		btn_next.custom_minimum_size = Vector2(clampf(vp.x * 0.12, 120.0, 164.0), 42.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		_advance()


func _show_line() -> void:
	if _line_idx >= _extra_lines.size():
		_finish_cutscene()
		return
	var line: Dictionary = _extra_lines[_line_idx]
	var speaker_name := str(line.get("speaker", "Narrador"))
	lbl_speaker.text = speaker_name
	lbl_emotion.text = "[%s]" % str(line.get("emotion", "NEUTRAL"))
	_update_portrait(speaker_name)
	lbl_text.text = str(line.get("text", ""))
	lbl_text.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(lbl_text, "visible_ratio", 1.0, 0.35)
	AudioManager.play_notification()


func _update_portrait(speaker: String) -> void:
	var s := speaker.to_lower()
	var tex_path := ""
	if "protagonista" in s or "epílogo" in s:
		tex_path = "res://assets/images/characters/protagonist/protagonist_preview.png"
	elif "elena" in s:
		tex_path = "res://assets/images/characters/allies/elena_portrait.png"
	elif "carmen" in s:
		tex_path = "res://assets/images/characters/allies/carmen_portrait.png"
	elif "marcus" in s:
		tex_path = "res://assets/images/characters/allies/marcus.png"
	elif "sora" in s:
		tex_path = "res://assets/images/characters/allies/sora.png"
	elif "valeria" in s:
		tex_path = "res://assets/images/characters/allies/valeria.png"
	elif "dante" in s:
		tex_path = "res://assets/images/characters/allies/dante.png"
	elif "vane" in s:
		tex_path = "res://assets/images/characters/villain/vane_normal.png"
	elif "sacerdote" in s:
		tex_path = "res://assets/images/characters/npcs/character_016.png"
	elif "narrador" in s:
		tex_path = "res://assets/images/characters/npcs/character_012.png"
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		portrait_tex.texture = load(tex_path)
		portrait_tex.visible = true
	else:
		portrait_tex.visible = false


func _advance() -> void:
	AudioManager.play_ui_click()
	_line_idx += 1
	_show_line()


func _finish_cutscene() -> void:
	# Confirm ending completion only after ending cinematic finishes
	if not GameManager.pending_ending_result.is_empty():
		var res := GameManager.pending_ending_result
		GameManager.pending_ending_result = {}
		NarrativeManager.confirm_ending_completed(str(res.get("type", "")), str(res.get("baby_gender", "")), int(res.get("score", 0)))
		SaveManager.save_game()

	var next_scene := GameManager.pending_cutscene_next_scene
	if next_scene.is_empty():
		next_scene = GameManager.SCENE_MENU
	if next_scene == GameManager.SCENE_LEVEL and GameManager.active_level != null:
		GameManager.start_level(GameManager.active_level)
	else:
		GameManager.change_scene(next_scene, 0.35)
