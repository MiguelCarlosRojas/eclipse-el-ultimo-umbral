class_name Combat3DStage
extends CanvasLayer

## Hybrid 2D + 3D Combat & Boss Transformation Stage powered by Godot Asset Store / Asset Library CC0 3D Rigs.
## Renders genuine rigged glTF 2.0 3D characters, weapons, Skeleton enemies, and 15 Boss forms
## inside a transparent SubViewport layered cleanly onto the 2D arena:
##   1) Triggered strictly on valid close-range melee hits (never on misses or out-of-range swings).
##   2) Executes unique per-boss Phase 2+ 3D Transformation Cinematics & live 3D Phase 2+ boss forms.
##   3) Synchronizes HP, status, facing, weapon attachments, and damage strictly from authoritative 2D logic.

signal cinematic_finished(boss_id: String, new_phase: int)

const HERO_BASE_Y := 0.0

var viewport_container: SubViewportContainer
var viewport_3d: SubViewport
var world_root: Node3D
var camera_3d: Camera3D
var dir_light: DirectionalLight3D
var accent_light: OmniLight3D
var hit_particles: GPUParticles3D
var arena_dais: MeshInstance3D
var rune_ring: MeshInstance3D
var stage_props_root: Node3D

var hero_pivot: Node3D
var hero_instance: Node3D
var hero_anim: AnimationPlayer
var hero_hand_r: Node3D
var hero_hand_l: Node3D
var attached_weapon_node: Node3D
var attached_offhand_node: Node3D
var _loaded_hero_model_path: String = ""
var last_weapon_attached: String = "__uninit__"

var target_pivot: Node3D
var target_instance: Node3D
var target_anim: AnimationPlayer
var loaded_target_key: String = ""

var phase_boss_pivot: Node3D
var phase_boss_instance: Node3D
var phase_boss_anim: AnimationPlayer
var phase_boss_key: String = ""
var tracked_boss_node: Node2D = null

var overlay_banner: PanelContainer
var banner_title: Label
var banner_sub: Label

var _packed_cache: Dictionary = {}
var _melee_clash_timer: float = 0.0
var _melee_clash_duration: float = 0.92
var _melee_facing_right: bool = true
var _cinematic_timer: float = 0.0
var _cinematic_duration: float = 0.0
var _cinematic_boss_id: String = ""
var _cinematic_phase: int = 2
var _cinematic_boss_node: Node2D = null
var _shake_amp: float = 0.0
var _orb_phase: float = 0.0

# QA Verification Telemetry
var active_3d_clash_count: int = 0
var last_hero_anim: String = ""
var last_enemy_anim: String = ""
var last_target_model: String = ""
var boss_cinematic_count: int = 0
var last_boss_cinematic_id: String = ""


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_3d_scene()
	_ensure_hero_rig()
	_hide_duel_stage()
	_update_responsive_stage()
	ResponsiveLayout.bind_resize(self, _update_responsive_stage)


func _exit_tree() -> void:
	_packed_cache.clear()


func _load_packed(path: String) -> PackedScene:
	if path.is_empty():
		return null
	if _packed_cache.has(path):
		return _packed_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		return null
	var ps := load(path) as PackedScene
	if ps != null:
		_packed_cache[path] = ps
	return ps


func _update_responsive_stage() -> void:
	var vp := ResponsiveLayout.get_viewport_size(self)
	if is_instance_valid(camera_3d):
		var aspect := vp.x / maxf(1.0, vp.y)
		camera_3d.fov = 50.0 if aspect < 1.55 else (39.0 if aspect >= 2.0 else 44.0)
	if is_instance_valid(overlay_banner):
		var aspect := vp.x / maxf(1.0, vp.y)
		overlay_banner.anchor_left = 0.14 if aspect < 1.5 else (0.28 if aspect >= 2.0 else 0.22)
		overlay_banner.anchor_right = 1.0 - overlay_banner.anchor_left


func _get_save_mgr() -> Node:
	return get_node_or_null("/root/SaveManager")


func _build_3d_scene() -> void:
	viewport_container = SubViewportContainer.new()
	viewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_container)

	viewport_3d = SubViewport.new()
	viewport_3d.size = Vector2i(1280, 720)
	viewport_3d.transparent_bg = true
	viewport_3d.own_world_3d = true
	var sm_ref := _get_save_mgr()
	var gs: Dictionary = sm_ref.get("graphics_settings") if (sm_ref != null and sm_ref.get("graphics_settings") is Dictionary) else {}
	var q := str(gs.get("quality", "HIGH"))
	viewport_3d.msaa_3d = Viewport.MSAA_DISABLED if q == "LOW" else Viewport.MSAA_2X
	viewport_3d.handle_input_locally = false
	viewport_container.add_child(viewport_3d)

	world_root = Node3D.new()
	viewport_3d.add_child(world_root)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.44, 0.60)
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	world_root.add_child(env_node)

	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0.0, 1.52, 4.75)
	camera_3d.fov = 44.0
	world_root.add_child(camera_3d)

	dir_light = DirectionalLight3D.new()
	dir_light.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
	dir_light.light_color = Color(0.96, 0.90, 0.82)
	dir_light.light_energy = 0.82
	dir_light.shadow_enabled = (q != "LOW") and bool(gs.get("shadows", true))
	world_root.add_child(dir_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(16.0, -145.0, 0.0)
	rim_light.light_color = Color(0.76, 0.26, 0.38)
	rim_light.light_energy = 0.48
	world_root.add_child(rim_light)

	accent_light = OmniLight3D.new()
	accent_light.position = Vector3(0.0, 1.6, 1.25)
	accent_light.light_color = Color(0.95, 0.34, 0.26)
	accent_light.light_energy = 0.72
	accent_light.omni_range = 7.0
	world_root.add_child(accent_light)

	# 3D Stone Combat Dais & Glowing Umbral Ring
	arena_dais = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.45
	cyl.bottom_radius = 2.72
	cyl.height = 0.22
	arena_dais.mesh = cyl
	arena_dais.position = Vector3(0.0, -0.11, 0.0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.08, 0.085, 0.125, 0.90)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.roughness = 0.62
	dmat.metallic = 0.28
	arena_dais.material_override = dmat
	world_root.add_child(arena_dais)

	rune_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 2.30
	tor.outer_radius = 2.44
	rune_ring.mesh = tor
	rune_ring.position = Vector3(0.0, 0.01, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.92, 0.24, 0.30, 0.88)
	rmat.emission_enabled = true
	rmat.emission = Color(0.92, 0.24, 0.30)
	rmat.emission_energy_multiplier = 1.65
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rune_ring.material_override = rmat
	world_root.add_child(rune_ring)

	stage_props_root = Node3D.new()
	world_root.add_child(stage_props_root)
	if q != "LOW":
		_populate_gothic_stage_props()

	# 3D Spark Particles on Hit / Transformation
	hit_particles = GPUParticles3D.new()
	hit_particles.emitting = false
	hit_particles.one_shot = true
	hit_particles.amount = 24
	hit_particles.lifetime = 0.45
	hit_particles.explosiveness = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 160.0
	pm.initial_velocity_min = 2.2
	pm.initial_velocity_max = 5.4
	pm.gravity = Vector3(0, -6.5, 0)
	hit_particles.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.024
	sm.height = 0.048
	var spm := StandardMaterial3D.new()
	spm.emission_enabled = true
	spm.emission = Color(1.0, 0.50, 0.18)
	spm.emission_energy_multiplier = 1.6
	sm.material = spm
	hit_particles.draw_pass_1 = sm
	hit_particles.position = Vector3(0.0, 1.15, 0.0)
	world_root.add_child(hit_particles)

	hero_pivot = Node3D.new()
	hero_pivot.position = Vector3(-0.78, HERO_BASE_Y, 0.0)
	world_root.add_child(hero_pivot)

	target_pivot = Node3D.new()
	target_pivot.position = Vector3(0.78, HERO_BASE_Y, 0.0)
	world_root.add_child(target_pivot)

	phase_boss_pivot = Node3D.new()
	phase_boss_pivot.visible = false
	world_root.add_child(phase_boss_pivot)

	overlay_banner = PanelContainer.new()
	overlay_banner.visible = false
	overlay_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_banner.anchor_left = 0.22
	overlay_banner.anchor_right = 0.78
	overlay_banner.anchor_top = 0.78
	overlay_banner.anchor_bottom = 0.89
	AnimatedPanel.apply(overlay_banner, Color(0.88, 0.26, 0.28, 0.90), Color(0.04, 0.04, 0.07, 0.84))
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay_banner.add_child(vb)
	banner_title = Label.new()
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_title.add_theme_font_size_override("font_size", 20)
	banner_title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.42))
	vb.add_child(banner_title)
	banner_sub = Label.new()
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.add_theme_font_size_override("font_size", 13)
	banner_sub.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94))
	vb.add_child(banner_sub)
	add_child(overlay_banner)


func _populate_gothic_stage_props() -> void:
	var props := [
		{"path": Combat3DCatalog.STAGE_BASE + "arch_gate.gltf", "pos": Vector3(0.0, 0.0, -2.35), "rot_y": 0.0, "scale": 0.56},
		{"path": Combat3DCatalog.STAGE_BASE + "pillar.gltf", "pos": Vector3(-2.15, 0.0, -1.35), "rot_y": 15.0, "scale": 0.62},
		{"path": Combat3DCatalog.STAGE_BASE + "pillar.gltf", "pos": Vector3(2.15, 0.0, -1.35), "rot_y": -15.0, "scale": 0.62},
		{"path": Combat3DCatalog.STAGE_BASE + "torch_lit.gltf.glb", "pos": Vector3(-1.75, 0.0, -1.05), "rot_y": 25.0, "scale": 0.72},
		{"path": Combat3DCatalog.STAGE_BASE + "torch_lit.gltf.glb", "pos": Vector3(1.75, 0.0, -1.05), "rot_y": -25.0, "scale": 0.72},
		{"path": Combat3DCatalog.STAGE_BASE + "candle_triple.gltf", "pos": Vector3(-1.55, 0.0, 0.95), "rot_y": 20.0, "scale": 0.65},
		{"path": Combat3DCatalog.STAGE_BASE + "candle_triple.gltf", "pos": Vector3(1.55, 0.0, 0.95), "rot_y": -20.0, "scale": 0.65},
	]
	for p: Dictionary in props:
		var ps := _load_packed(str(p["path"]))
		if ps == null:
			continue
		var inst := ps.instantiate() as Node3D
		if inst != null:
			inst.position = p["pos"]
			inst.rotation_degrees = Vector3(0.0, float(p["rot_y"]), 0.0)
			var sc := float(p["scale"])
			inst.scale = Vector3(sc, sc, sc)
			stage_props_root.add_child(inst)


func _ensure_hero_rig() -> void:
	var sm_ref := _get_save_mgr()
	var raw_char := str(sm_ref.get("selected_character_id")) if sm_ref != null else "duelist"
	var style_id := CombatStyleRegistry.normalize_style_id(raw_char)
	var cfg := Combat3DCatalog.get_hero_config(style_id)
	var mpath := str(cfg.get("model", Combat3DCatalog.CHAR_BASE + "Rogue_Hooded.glb"))
	if mpath == _loaded_hero_model_path and hero_instance != null and is_instance_valid(hero_instance):
		return
	_loaded_hero_model_path = mpath
	last_weapon_attached = "__uninit__"
	if hero_instance != null and is_instance_valid(hero_instance):
		hero_instance.queue_free()
		hero_instance = null
		attached_weapon_node = null
		attached_offhand_node = null
	var packed := _load_packed(mpath)
	if packed == null:
		return
	hero_instance = packed.instantiate() as Node3D
	if hero_instance == null:
		return
	var sc := float(cfg.get("scale", 0.78))
	hero_instance.scale = Vector3(sc, sc, sc)
	Combat3DCatalog.hide_builtin_gear(hero_instance)
	var tint: Color = cfg.get("tint", Color.WHITE)
	Combat3DCatalog.apply_rim_tint(hero_instance, tint, 0.0)
	hero_pivot.add_child(hero_instance)
	hero_anim = Combat3DCatalog.find_anim_player(hero_instance)
	hero_hand_r = Combat3DCatalog.find_or_create_hand_socket(hero_instance, true)
	hero_hand_l = Combat3DCatalog.find_or_create_hand_socket(hero_instance, false)


func _attach_gear_pair(hand_r: Node3D, hand_l: Node3D, weapon_path: String, offhand_path: String, scale_f: float = 1.0) -> Array[Node3D]:
	var created: Array[Node3D] = [null, null]
	if hand_r != null and not weapon_path.is_empty():
		var wp := _load_packed(weapon_path)
		if wp != null:
			var wn := wp.instantiate() as Node3D
			if wn != null:
				wn.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				wn.scale = Vector3(scale_f, scale_f, scale_f)
				hand_r.add_child(wn)
				created[0] = wn
	if hand_l != null and not offhand_path.is_empty():
		var op := _load_packed(offhand_path)
		if op != null:
			var on := op.instantiate() as Node3D
			if on != null:
				on.rotation_degrees = Vector3(0.0, 0.0, 0.0)
				on.scale = Vector3(scale_f, scale_f, scale_f)
				hand_l.add_child(on)
				created[1] = on
	return created


func _attach_weapon_3d(weapon_id: String) -> void:
	_ensure_hero_rig()
	if weapon_id == last_weapon_attached:
		return
	last_weapon_attached = weapon_id
	if attached_weapon_node != null and is_instance_valid(attached_weapon_node):
		attached_weapon_node.queue_free()
		attached_weapon_node = null
	if attached_offhand_node != null and is_instance_valid(attached_offhand_node):
		attached_offhand_node.queue_free()
		attached_offhand_node = null
	if weapon_id == "unarmed" or weapon_id.is_empty():
		return
	var wcfg := Combat3DCatalog.get_weapon_config(weapon_id)
	var pair := _attach_gear_pair(
		hero_hand_r,
		hero_hand_l,
		str(wcfg.get("path", Combat3DCatalog.WEAP_BASE + "sword_1handed.gltf")),
		str(wcfg.get("offhand", "")),
		float(wcfg.get("scale", 1.0))
	)
	attached_weapon_node = pair[0]
	attached_offhand_node = pair[1]


func _load_target_rig(key: String, cfg: Dictionary, emission_strength: float = 0.0) -> void:
	if key == loaded_target_key and target_instance != null and is_instance_valid(target_instance):
		return
	loaded_target_key = key
	if target_instance != null and is_instance_valid(target_instance):
		target_instance.queue_free()
		target_instance = null
		target_anim = null
	var mpath := str(cfg.get("model", Combat3DCatalog.CHAR_BASE + "Skeleton_Rogue.glb"))
	var packed := _load_packed(mpath)
	if packed == null:
		return
	target_instance = packed.instantiate() as Node3D
	if target_instance == null:
		return
	var sc := float(cfg.get("scale", 0.78))
	target_instance.scale = Vector3(sc, sc, sc)
	Combat3DCatalog.hide_builtin_gear(target_instance)
	var tint: Color = cfg.get("tint", cfg.get("aura", Color.WHITE))
	Combat3DCatalog.apply_rim_tint(target_instance, tint, emission_strength)
	var hr := Combat3DCatalog.find_or_create_hand_socket(target_instance, true)
	var hl := Combat3DCatalog.find_or_create_hand_socket(target_instance, false)
	_attach_gear_pair(hr, hl, str(cfg.get("weapon", "")), str(cfg.get("offhand", "")), 1.0)
	target_pivot.add_child(target_instance)
	target_anim = Combat3DCatalog.find_anim_player(target_instance)


func trigger_melee_clash(
	target_node: Node2D,
	weapon_id: String,
	attack_kind: String,
	attack_pattern: String,
	combo_step: int,
	facing_right: bool,
	damage: int,
	is_crit: bool,
	hit_tint: Color,
	killed: bool = false
) -> void:
	if _cinematic_timer > 0.0 or target_node == null or not is_instance_valid(target_node):
		return

	var target_key := "enemy:scout"
	var target_cfg: Dictionary = Combat3DCatalog.get_enemy_config("scout")
	var emissive := 0.0
	if target_node.is_in_group("bosses") and "boss_data" in target_node and target_node.boss_data != null:
		var bid := str(target_node.boss_data.id)
		var ph := int(target_node.get("_phase")) if "_phase" in target_node else 1
		target_key = "boss:%s:%d" % [bid, ph]
		target_cfg = Combat3DCatalog.get_boss_config(bid, ph)
		emissive = 0.25 if ph >= 2 else 0.08
	elif "archetype" in target_node:
		var arch := str(target_node.archetype)
		target_key = "enemy:%s" % arch
		target_cfg = Combat3DCatalog.get_enemy_config(arch)

	_load_target_rig(target_key, target_cfg, emissive)
	_attach_weapon_3d(weapon_id)
	last_target_model = str(target_cfg.get("model", ""))
	_melee_facing_right = facing_right

	var dir_s := 1.0 if facing_right else -1.0
	hero_pivot.position = Vector3(-0.78 * dir_s, HERO_BASE_Y, 0.0)
	hero_pivot.rotation_degrees = Vector3(0.0, 90.0 * dir_s, 0.0)
	target_pivot.position = Vector3(0.78 * dir_s, HERO_BASE_Y, 0.0)
	target_pivot.rotation_degrees = Vector3(0.0, -90.0 * dir_s, 0.0)

	var anim_cands := _pick_hero_anim_candidates(weapon_id, attack_kind, attack_pattern, combo_step, is_crit)
	var resolved_h := Combat3DCatalog.resolve_animation(hero_anim, anim_cands)
	last_hero_anim = resolved_h
	if hero_anim != null and not resolved_h.is_empty():
		hero_anim.stop()
		hero_anim.play(resolved_h)

	var e_cands: Array[String] = ["Hit_B", "Hit_A", "Idle_Combat"]
	if killed:
		e_cands = ["Death_C_Skeletons", "Death_A", "Death_B"]
	var resolved_e := Combat3DCatalog.resolve_animation(target_anim, e_cands)
	last_enemy_anim = resolved_e
	if target_anim != null and not resolved_e.is_empty():
		target_anim.stop()
		target_anim.play(resolved_e)

	accent_light.light_color = Color(1.0, 0.72, 0.24) if is_crit else hit_tint
	accent_light.light_energy = 1.6 if is_crit else 1.05
	var rmat := rune_ring.material_override as StandardMaterial3D
	if rmat != null:
		rmat.emission = accent_light.light_color
	hit_particles.position = Vector3(0.42 * dir_s, 1.15, 0.0)
	hit_particles.restart()
	hit_particles.emitting = true

	_shake_amp = 0.12 if is_crit else 0.06
	_melee_clash_duration = 1.02 if is_crit else 0.82
	_melee_clash_timer = _melee_clash_duration
	active_3d_clash_count += 1

	hero_pivot.visible = true
	target_pivot.visible = true
	phase_boss_pivot.visible = false
	phase_boss_pivot.scale = Vector3.ONE
	arena_dais.visible = true
	rune_ring.visible = true
	stage_props_root.visible = true
	viewport_container.visible = true
	if is_crit:
		banner_title.text = "¡IMPACTO CRÍTICO 3D! (%d)" % damage
		banner_sub.text = "Arma: %s" % ("Artes Marciales" if weapon_id == "unarmed" else weapon_id.replace("weapon_", "").replace("_", " ").capitalize())
		overlay_banner.visible = true
	else:
		overlay_banner.visible = false


func trigger_boss_phase_transformation(boss_node: Node2D, boss_data: DataModels.BossData, new_phase: int, phase_title: String) -> void:
	if boss_node == null or boss_data == null:
		return
	var bcfg := Combat3DCatalog.get_boss_config(boss_data.id, new_phase)
	var bpath := str(bcfg.get("model", ""))
	if bpath.is_empty():
		return
	tracked_boss_node = boss_node
	_cinematic_boss_node = boss_node
	_cinematic_boss_id = boss_data.id
	_cinematic_phase = new_phase
	_cinematic_duration = 1.85
	_cinematic_timer = _cinematic_duration
	_melee_clash_timer = 0.0
	boss_cinematic_count += 1
	last_boss_cinematic_id = boss_data.id

	if boss_node.has_method("set_cinematic_hold"):
		boss_node.set_cinematic_hold(true)

	var p_key := "%s:%d" % [boss_data.id, new_phase]
	if phase_boss_key != p_key or phase_boss_instance == null:
		phase_boss_key = p_key
		if phase_boss_instance != null and is_instance_valid(phase_boss_instance):
			phase_boss_instance.queue_free()
			phase_boss_instance = null
		var packed := _load_packed(bpath)
		if packed != null:
			phase_boss_instance = packed.instantiate() as Node3D
			if phase_boss_instance != null:
				Combat3DCatalog.hide_builtin_gear(phase_boss_instance)
				var aura: Color = bcfg.get("aura", Color(0.92, 0.28, 0.42))
				Combat3DCatalog.apply_rim_tint(phase_boss_instance, aura, 0.30 + float(new_phase) * 0.12)
				var hr := Combat3DCatalog.find_or_create_hand_socket(phase_boss_instance, true)
				var hl := Combat3DCatalog.find_or_create_hand_socket(phase_boss_instance, false)
				_attach_gear_pair(hr, hl, str(bcfg.get("weapon", "")), str(bcfg.get("offhand", "")), 1.05)
				phase_boss_pivot.add_child(phase_boss_instance)
				phase_boss_anim = Combat3DCatalog.find_anim_player(phase_boss_instance)

	hero_pivot.visible = false
	target_pivot.visible = false
	phase_boss_pivot.visible = true
	var boss_s := float(bcfg.get("scale", 0.95))
	phase_boss_pivot.scale = Vector3(boss_s, boss_s, boss_s)
	phase_boss_pivot.position = Vector3(0.0, HERO_BASE_Y, 0.0)
	phase_boss_pivot.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	arena_dais.visible = true
	rune_ring.visible = true
	stage_props_root.visible = true
	viewport_container.visible = true

	var col: Color = bcfg.get("aura", Color(0.92, 0.28, 0.42))
	accent_light.light_color = col
	accent_light.light_energy = 1.75
	var rmat := rune_ring.material_override as StandardMaterial3D
	if rmat != null:
		rmat.emission = col
	hit_particles.position = Vector3(0.0, 1.35, 0.0)
	hit_particles.restart()
	hit_particles.emitting = true

	var t_anim := Combat3DCatalog.resolve_animation(phase_boss_anim, ["Skeletons_Awaken_Standing", "Spellcast_Summon", "Spellcast_Raise", "Cheer"])
	if phase_boss_anim != null and not t_anim.is_empty():
		phase_boss_anim.stop()
		phase_boss_anim.play(t_anim)

	banner_title.text = "%s — FASE %d" % [boss_data.name.to_upper(), new_phase]
	banner_sub.text = "%s | Transformación 3D del Umbral" % phase_title
	overlay_banner.visible = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("res://assets/audio/sound_effects/secret_unlock.wav", 60, 0.85)


func _pick_hero_anim_candidates(weapon_id: String, kind: String, pattern: String, step: int, is_crit: bool) -> Array[String]:
	if is_crit and kind == "special":
		return ["Spellcast_Raise", "2H_Melee_Attack_Spin", "1H_Melee_Attack_Chop"]
	if kind == "air":
		return ["Jump_Full_Short", "1H_Melee_Attack_Jump_Chop", "Unarmed_Melee_Attack_Kick"]
	if weapon_id == "unarmed":
		if kind == "heavy":
			return ["Unarmed_Melee_Attack_Kick", "Unarmed_Melee_Attack_Punch_B"]
		if step % 3 == 2:
			return ["Unarmed_Melee_Attack_Kick", "Unarmed_Melee_Attack_Punch_B"]
		return ["Unarmed_Melee_Attack_Punch_A", "Unarmed_Melee_Attack_Punch_B"]
	if pattern == "MELEE_WHIP" or weapon_id in ["weapon_lunar_bloom_whip", "weapon_echo_tome"]:
		return ["Spellcast_Shoot", "Spellcast_Raise", "1H_Melee_Attack_Slice_Horizontal"]
	if weapon_id in ["weapon_oak_bow", "weapon_plasma_rifle", "weapon_rail_revolver"]:
		return ["2H_Ranged_Shoot", "1H_Ranged_Shoot", "Spellcast_Shoot"]
	var wcfg := Combat3DCatalog.get_weapon_config(weapon_id)
	var grip := str(wcfg.get("grip", "1H"))
	if kind == "heavy":
		return ["2H_Melee_Attack_Spin", "2H_Melee_Attack_Chop", "1H_Melee_Attack_Stab"]
	if grip == "2H":
		return ["2H_Melee_Attack_Chop" if step % 2 == 1 else "2H_Melee_Attack_Slice", "1H_Melee_Attack_Chop"]
	return ["1H_Melee_Attack_Chop" if step % 3 == 2 else "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal"]


func notify_boss_3d_attack(exec_kind: String) -> void:
	if phase_boss_anim == null or not is_instance_valid(phase_boss_anim) or _cinematic_timer > 0.0:
		return
	var cands: Array[String] = ["2H_Melee_Attack_Chop", "1H_Melee_Attack_Chop"]
	if exec_kind in ["boss_beam", "boss_barrage"]:
		cands = ["Spellcast_Shoot", "Spellcast_Long", "1H_Ranged_Shoot"]
	elif exec_kind in ["boss_charge"]:
		cands = ["Running_A", "Dodge_Forward", "1H_Melee_Attack_Stab"]
	elif exec_kind in ["boss_ring", "boss_nova", "boss_vortex", "boss_combo"]:
		cands = ["2H_Melee_Attack_Spin", "Spellcast_Raise", "Taunt"]
	var picked := Combat3DCatalog.resolve_animation(phase_boss_anim, cands)
	if not picked.is_empty():
		phase_boss_anim.stop()
		phase_boss_anim.play(picked)


func play_hero_3d_dodge() -> void:
	if _melee_clash_timer > 0.0 and hero_anim != null:
		var anim := Combat3DCatalog.resolve_animation(hero_anim, ["Dodge_Forward", "Dodge_Backward"])
		if not anim.is_empty():
			hero_anim.stop()
			hero_anim.play(anim)
			last_hero_anim = anim


func is_3d_combat_active() -> bool:
	return _melee_clash_timer > 0.0 or _cinematic_timer > 0.0 or (tracked_boss_node != null and is_instance_valid(tracked_boss_node) and phase_boss_pivot.visible)


func _hide_duel_stage() -> void:
	hero_pivot.visible = false
	target_pivot.visible = false
	arena_dais.visible = false
	rune_ring.visible = false
	stage_props_root.visible = false
	overlay_banner.visible = false
	if tracked_boss_node == null or not is_instance_valid(tracked_boss_node):
		phase_boss_pivot.visible = false
		viewport_container.visible = false


func _process(delta: float) -> void:
	var dt := minf(delta, 0.04)
	_orb_phase += dt
	if _cinematic_timer > 0.0:
		_cinematic_timer -= dt
		var p := 1.0 - clampf(_cinematic_timer / maxf(0.01, _cinematic_duration), 0.0, 1.0)
		var ang := lerpf(-0.65, 0.75, p)
		camera_3d.position = Vector3(sin(ang) * 5.2, 1.52 + sin(p * PI) * 0.35, cos(ang) * 5.2)
		camera_3d.look_at(Vector3(0.0, 1.15, 0.0), Vector3.UP)
		rune_ring.rotation.y += dt * 2.4
		if _cinematic_timer <= 0.0:
			overlay_banner.visible = false
			if _cinematic_boss_node != null and is_instance_valid(_cinematic_boss_node) and _cinematic_boss_node.has_method("set_cinematic_hold"):
				_cinematic_boss_node.set_cinematic_hold(false)
			var idle_anim := Combat3DCatalog.resolve_animation(phase_boss_anim, ["Idle_Combat", "2H_Melee_Idle", "Idle"])
			if phase_boss_anim != null and not idle_anim.is_empty():
				phase_boss_anim.play(idle_anim)
			cinematic_finished.emit(_cinematic_boss_id, _cinematic_phase)
		return

	if _melee_clash_timer > 0.0:
		_melee_clash_timer -= dt
		_shake_amp = maxf(0.0, _shake_amp - dt * 0.25)
		var sx := sin(Time.get_ticks_msec() * 0.07) * _shake_amp
		var sy := cos(Time.get_ticks_msec() * 0.09) * _shake_amp
		var dir_s := 1.0 if _melee_facing_right else -1.0
		camera_3d.position = Vector3(0.28 * dir_s + sx, 1.54 + sy, 4.65)
		camera_3d.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
		rune_ring.rotation.y += dt * 1.4
		if _melee_clash_timer <= 0.0:
			_hide_duel_stage()
		return

	if tracked_boss_node != null and is_instance_valid(tracked_boss_node) and phase_boss_instance != null:
		if "current_health" in tracked_boss_node and int(tracked_boss_node.current_health) <= 0:
			tracked_boss_node = null
			_hide_duel_stage()
			return
		phase_boss_pivot.visible = true
		var live_s := 0.44
		phase_boss_pivot.scale = Vector3(live_s, live_s, live_s)
		viewport_container.visible = true
		arena_dais.visible = false
		stage_props_root.visible = false
		var b_pos := tracked_boss_node.global_position
		var cam := get_viewport().get_camera_2d()
		var vp_size := get_viewport().get_visible_rect().size
		var screen_pos := b_pos
		if cam != null:
			screen_pos = (b_pos - cam.get_screen_center_position()) * cam.zoom + vp_size * 0.5
		var norm_x := clampf((screen_pos.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0, -0.82, 0.82)
		var norm_y := clampf(1.0 - (screen_pos.y / maxf(1.0, vp_size.y)) * 2.0, -0.68, 0.68)
		phase_boss_pivot.position = Vector3(norm_x * 2.35, norm_y * 1.25 - 0.15, 0.0)
		var dir_b := -1.0
		if "sprite" in tracked_boss_node and is_instance_valid(tracked_boss_node.sprite) and "flip_h" in tracked_boss_node.sprite:
			dir_b = -1.0 if bool(tracked_boss_node.sprite.flip_h) else 1.0
		phase_boss_pivot.rotation_degrees = Vector3(0.0, 90.0 * dir_b, 0.0)
		camera_3d.position = Vector3(0.0, 1.35, 4.75)
		camera_3d.look_at(Vector3(0.0, 0.65, 0.0), Vector3.UP)
		rune_ring.visible = false
	elif phase_boss_pivot.visible:
		tracked_boss_node = null
		_hide_duel_stage()
