extends Control

## Boot screen for ECLIPSE: El Último Umbral:
## Validates data registries, initializes local save profile, starts music,
## animates crest reveal, and enters Main Menu.

@onready var vbox: VBoxContainer = $CenterContainer/VBox
@onready var logo_tex: TextureRect = $CenterContainer/VBox/LogoTexture
@onready var status_label: Label = $CenterContainer/VBox/StatusLabel
@onready var progress_bar: ProgressBar = $CenterContainer/VBox/ProgressBar


func _ready() -> void:
	SaveManager.ensure_local_profile()
	AudioManager.play_music("res://assets/audio/music/cinematic_main_theme.wav", 0.4)
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)
	UIAnimator.animate_panel_enter(logo_tex, Vector2(0.0, -14.0), 0.38)
	var tw := create_tween()
	tw.tween_property(progress_bar, "value", 100.0, UIAnimator.anim_duration(0.55))
	tw.tween_callback(_on_boot_complete)


func _apply_responsive_layout() -> void:
	var vp := ResponsiveLayout.get_viewport_size(self)
	var w := clampf(vp.x * 0.44, minf(280.0, vp.x * 0.86), 620.0)
	var logo_h := clampf(vp.y * 0.21, 96.0, 172.0)
	if is_instance_valid(vbox):
		vbox.custom_minimum_size = Vector2(w, 0.0)
	if is_instance_valid(logo_tex):
		logo_tex.custom_minimum_size = Vector2(w, logo_h)


func _on_boot_complete() -> void:
	var lvl_count := ProgressionManager.levels.size()
	var map_count := ProgressionManager.maps.size()
	status_label.text = "ECLIPSE listo — %d mundos y %d sectores" % [map_count, lvl_count]
	GameManager.change_scene(GameManager.SCENE_MENU, 0.32)
