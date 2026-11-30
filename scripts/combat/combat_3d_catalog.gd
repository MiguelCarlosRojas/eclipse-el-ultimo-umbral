class_name Combat3DCatalog
extends RefCounted

## Curated Godot Store & Asset Library (CC0) 3D Asset Registry for ECLIPSE: El Último Umbral.
## Maps Combat Styles (10), Enemy Archetypes (4), Boss Forms (15), Weapons (16), and Props
## onto imported glTF 2.0 rigged characters & gear under assets/models3d/store_cc0/.

const CHAR_BASE := "res://assets/models3d/store_cc0/characters/"
const WEAP_BASE := "res://assets/models3d/store_cc0/weapons/"
const STAGE_BASE := "res://assets/models3d/store_cc0/stage/"

const GEAR_MESH_NAMES := [
	"1H_Sword", "1H_Sword_Offhand", "2H_Sword",
	"Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield",
	"Knife", "Knife_Offhand", "1H_Crossbow", "2H_Crossbow", "Throwable",
	"1H_Axe", "1H_Axe_Offhand", "2H_Axe", "Barbarian_Round_Shield", "Mug",
	"Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff",
]

const STYLE_TO_HERO_MODEL := {
	"duelist": {"model": CHAR_BASE + "Rogue.glb", "scale": 0.78, "tint": Color(1.0, 0.94, 0.94)},
	"blood_reaper": {"model": CHAR_BASE + "Rogue.glb", "scale": 0.78, "tint": Color(1.05, 0.76, 0.78)},
	"shadow_hunter": {"model": CHAR_BASE + "Rogue_Hooded.glb", "scale": 0.78, "tint": Color(0.86, 0.92, 1.0)},
	"umbral_scribe": {"model": CHAR_BASE + "Rogue_Hooded.glb", "scale": 0.78, "tint": Color(0.84, 0.78, 1.04)},
	"void_monk": {"model": CHAR_BASE + "Rogue_Hooded.glb", "scale": 0.78, "tint": Color(0.76, 0.92, 1.0)},
	"threshold_guardian": {"model": CHAR_BASE + "Knight.glb", "scale": 0.80, "tint": Color(1.0, 0.96, 0.90)},
	"solar_paladin": {"model": CHAR_BASE + "Knight.glb", "scale": 0.80, "tint": Color(1.08, 1.02, 0.82)},
	"iron_juggernaut": {"model": CHAR_BASE + "Knight.glb", "scale": 0.82, "tint": Color(0.88, 0.90, 0.96)},
	"crimson_berserker": {"model": CHAR_BASE + "Barbarian.glb", "scale": 0.82, "tint": Color(1.06, 0.82, 0.82)},
	"arcane_weaver": {"model": CHAR_BASE + "Mage.glb", "scale": 0.78, "tint": Color(0.90, 0.84, 1.08)},
}

const ENEMY_RIGS := {
	"scout": {"model": CHAR_BASE + "Skeleton_Rogue.glb", "scale": 0.76, "weapon": WEAP_BASE + "Skeleton_Blade.gltf", "offhand": "", "tint": Color(0.82, 1.05, 0.86)},
	"turret": {"model": CHAR_BASE + "Skeleton_Minion.glb", "scale": 0.78, "weapon": WEAP_BASE + "Skeleton_Crossbow.gltf", "offhand": "", "tint": Color(1.05, 0.90, 0.74)},
	"wraith": {"model": CHAR_BASE + "Skeleton_Mage.glb", "scale": 0.80, "weapon": WEAP_BASE + "Skeleton_Staff.gltf", "offhand": "", "tint": Color(0.80, 0.78, 1.15)},
	"sentinel": {"model": CHAR_BASE + "Skeleton_Warrior.glb", "scale": 0.86, "weapon": WEAP_BASE + "Skeleton_Axe.gltf", "offhand": WEAP_BASE + "Skeleton_Shield_Large_A.gltf", "tint": Color(0.90, 0.92, 0.98)},
}

const WEAPON_MODELS := {
	"weapon_rusty_blade": {"path": WEAP_BASE + "dagger.gltf", "offhand": "", "grip": "1H", "scale": 0.95},
	"weapon_oak_bow": {"path": WEAP_BASE + "crossbow_2handed.gltf", "offhand": "", "grip": "RANGED", "scale": 0.92},
	"weapon_tidal_blade": {"path": WEAP_BASE + "sword_1handed.gltf", "offhand": "", "grip": "1H", "scale": 1.02},
	"weapon_seismic_hammer": {"path": WEAP_BASE + "axe_2handed.gltf", "offhand": "", "grip": "2H", "scale": 1.06},
	"weapon_voltaic_scalpel": {"path": WEAP_BASE + "dagger.gltf", "offhand": "", "grip": "1H", "scale": 1.05},
	"weapon_plasma_rifle": {"path": WEAP_BASE + "crossbow_2handed.gltf", "offhand": "", "grip": "RANGED", "scale": 1.0},
	"weapon_spectral_scythe": {"path": WEAP_BASE + "Skeleton_Axe.gltf", "offhand": "", "grip": "2H", "scale": 1.08},
	"weapon_oath_halberd": {"path": WEAP_BASE + "sword_2handed.gltf", "offhand": WEAP_BASE + "shield_square_color.gltf", "grip": "2H", "scale": 1.06},
	"weapon_glacial_lance": {"path": WEAP_BASE + "Skeleton_Staff.gltf", "offhand": "", "grip": "2H", "scale": 1.05},
	"weapon_chronos_edge": {"path": WEAP_BASE + "sword_2handed_color.gltf", "offhand": "", "grip": "2H", "scale": 1.10},
	"weapon_echo_tome": {"path": WEAP_BASE + "wand.gltf", "offhand": WEAP_BASE + "spellbook_open.gltf", "grip": "MAGIC", "scale": 1.0},
	"weapon_crimson_injector": {"path": WEAP_BASE + "dagger.gltf", "offhand": WEAP_BASE + "spellbook_open.gltf", "grip": "1H", "scale": 1.02},
	"weapon_rail_revolver": {"path": WEAP_BASE + "crossbow_1handed.gltf", "offhand": "", "grip": "RANGED", "scale": 1.0},
	"weapon_eclipse_reaver": {"path": WEAP_BASE + "Skeleton_Blade.gltf", "offhand": WEAP_BASE + "shield_spikes_color.gltf", "grip": "2H", "scale": 1.12},
	"weapon_ashen_greatsword": {"path": WEAP_BASE + "sword_2handed_color.gltf", "offhand": "", "grip": "2H", "scale": 1.14},
	"weapon_lunar_bloom_whip": {"path": WEAP_BASE + "staff.gltf", "offhand": "", "grip": "MAGIC", "scale": 1.04},
}

const BOSS_RIGS := {
	"boss_1": {"model": CHAR_BASE + "Barbarian.glb", "scale": 0.96, "weapon": WEAP_BASE + "axe_2handed.gltf", "offhand": WEAP_BASE + "shield_round_barbarian.gltf", "aura": Color("#46e064")},
	"boss_2": {"model": CHAR_BASE + "Skeleton_Warrior.glb", "scale": 1.02, "weapon": WEAP_BASE + "Skeleton_Axe.gltf", "offhand": WEAP_BASE + "Skeleton_Shield_Large_B.gltf", "aura": Color("#38cfff")},
	"boss_3": {"model": CHAR_BASE + "Barbarian.glb", "scale": 1.08, "weapon": WEAP_BASE + "axe_2handed.gltf", "offhand": WEAP_BASE + "axe_1handed.gltf", "aura": Color("#ff9438")},
	"boss_4": {"model": CHAR_BASE + "Rogue_Hooded.glb", "scale": 0.92, "weapon": WEAP_BASE + "dagger.gltf", "offhand": WEAP_BASE + "spellbook_open.gltf", "aura": Color("#4cf2ba")},
	"boss_5": {"model": CHAR_BASE + "Knight.glb", "scale": 1.10, "weapon": WEAP_BASE + "crossbow_2handed.gltf", "offhand": WEAP_BASE + "shield_spikes.gltf", "aura": Color("#ff4055")},
	"boss_6": {"model": CHAR_BASE + "Skeleton_Rogue.glb", "scale": 0.98, "weapon": WEAP_BASE + "Skeleton_Blade.gltf", "offhand": WEAP_BASE + "Skeleton_Shield_Small_A.gltf", "aura": Color("#94e070")},
	"boss_7": {"model": CHAR_BASE + "Knight.glb", "scale": 1.02, "weapon": WEAP_BASE + "sword_2handed_color.gltf", "offhand": WEAP_BASE + "shield_square_color.gltf", "aura": Color("#ffda60")},
	"boss_8": {"model": CHAR_BASE + "Skeleton_Warrior.glb", "scale": 1.04, "weapon": WEAP_BASE + "sword_2handed.gltf", "offhand": WEAP_BASE + "Skeleton_Shield_Large_A.gltf", "aura": Color("#70e8ff")},
	"boss_9": {"model": CHAR_BASE + "Knight.glb", "scale": 1.06, "weapon": WEAP_BASE + "axe_1handed.gltf", "offhand": WEAP_BASE + "shield_spikes_color.gltf", "aura": Color("#ff6840")},
	"boss_10": {"model": CHAR_BASE + "Mage.glb", "p3_model": CHAR_BASE + "Skeleton_Mage.glb", "scale": 1.04, "weapon": WEAP_BASE + "staff.gltf", "p3_weapon": WEAP_BASE + "sword_2handed_color.gltf", "offhand": WEAP_BASE + "spellbook_open.gltf", "aura": Color("#cc48ff")},
	"secret_boss_1": {"model": CHAR_BASE + "Skeleton_Mage.glb", "scale": 0.98, "weapon": WEAP_BASE + "Skeleton_Staff.gltf", "offhand": WEAP_BASE + "spellbook_open.gltf", "aura": Color("#4ce8da")},
	"secret_boss_2": {"model": CHAR_BASE + "Barbarian.glb", "scale": 1.05, "weapon": WEAP_BASE + "Skeleton_Blade.gltf", "offhand": WEAP_BASE + "Skeleton_Blade.gltf", "aura": Color("#6cf542")},
	"secret_boss_3": {"model": CHAR_BASE + "Skeleton_Minion.glb", "scale": 1.02, "weapon": WEAP_BASE + "axe_1handed.gltf", "offhand": WEAP_BASE + "Skeleton_Shield_Large_B.gltf", "aura": Color("#ff9a32")},
	"secret_boss_4": {"model": CHAR_BASE + "Rogue_Hooded.glb", "scale": 0.96, "weapon": WEAP_BASE + "sword_2handed_color.gltf", "offhand": WEAP_BASE + "dagger.gltf", "aura": Color("#ff3c88")},
	"secret_boss_5": {"model": CHAR_BASE + "Skeleton_Mage.glb", "scale": 1.12, "weapon": WEAP_BASE + "sword_2handed_color.gltf", "offhand": WEAP_BASE + "Skeleton_Staff.gltf", "aura": Color("#8b66ff")},
}


static func get_hero_config(style_id: String) -> Dictionary:
	return STYLE_TO_HERO_MODEL.get(style_id, STYLE_TO_HERO_MODEL["shadow_hunter"])


static func get_enemy_config(archetype: String) -> Dictionary:
	return ENEMY_RIGS.get(archetype, ENEMY_RIGS["scout"])


static func get_boss_config(boss_id: String, phase: int = 1) -> Dictionary:
	var cfg: Dictionary = BOSS_RIGS.get(boss_id, BOSS_RIGS["boss_1"]).duplicate()
	if phase >= 3 and cfg.has("p3_model"):
		cfg["model"] = cfg["p3_model"]
	if phase >= 3 and cfg.has("p3_weapon"):
		cfg["weapon"] = cfg["p3_weapon"]
	return cfg


static func get_weapon_config(weapon_id: String) -> Dictionary:
	return WEAPON_MODELS.get(weapon_id, {})


static func hide_builtin_gear(root: Node) -> void:
	if root == null:
		return
	if root is MeshInstance3D and root.name in GEAR_MESH_NAMES:
		(root as MeshInstance3D).visible = false
	for c in root.get_children():
		hide_builtin_gear(c)


static func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for c in node.get_children():
		var found := find_skeleton(c)
		if found != null:
			return found
	return null


static func find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found := find_anim_player(c)
		if found != null:
			return found
	return null


static func find_or_create_hand_socket(rig_root: Node, is_right: bool = true) -> Node3D:
	if rig_root == null:
		return null
	var node_name := "handslot_r" if is_right else "handslot_l"
	var existing := rig_root.find_child(node_name, true, false)
	if existing is Node3D:
		return existing as Node3D
	var skel := find_skeleton(rig_root)
	if skel == null:
		return null
	var bone_name := "handslot.r" if is_right else "handslot.l"
	if skel.find_bone(bone_name) < 0:
		bone_name = "hand.r" if is_right else "hand.l"
	if skel.find_bone(bone_name) < 0:
		return null
	var sock := BoneAttachment3D.new()
	sock.name = node_name + "_dynamic"
	sock.bone_name = bone_name
	skel.add_child(sock)
	return sock


static func resolve_animation(ap: AnimationPlayer, candidates: Array) -> String:
	if ap == null:
		return ""
	for cand in candidates:
		if ap.has_animation(cand):
			return cand
	var all := ap.get_animation_list()
	return all[0] if all.size() > 0 else ""


static func apply_rim_tint(rig_root: Node, tint: Color, emission_strength: float = 0.0) -> void:
	if rig_root == null:
		return
	if rig_root is MeshInstance3D and (rig_root as MeshInstance3D).visible:
		var mi := rig_root as MeshInstance3D
		if mi.mesh != null:
			var sc := mi.mesh.get_surface_count()
			for idx in range(sc):
				var base_mat := mi.get_active_material(idx)
				if base_mat is StandardMaterial3D:
					var dup := base_mat.duplicate() as StandardMaterial3D
					dup.albedo_color = dup.albedo_color.lerp(dup.albedo_color * tint.lightened(0.25), 0.28)
					if emission_strength > 0.0:
						dup.emission_enabled = true
						dup.emission = tint
						dup.emission_energy_multiplier = emission_strength * 0.14
					mi.set_surface_override_material(idx, dup)
	for c in rig_root.get_children():
		apply_rim_tint(c, tint, emission_strength)
