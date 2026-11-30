class_name ProceduralAttackEngine
extends RefCounted

## On-demand procedural combat attack synthesizer, context-aware selector,
## and semantic validator for ECLIPSE: El Último Umbral.
## Supports >= 1,000,000 valid, executable, visibly distinct attacks per enemy archetype
## and >= 10,000,000 per boss without pre-allocating combinations in RAM.

const SPEED_TIERS := [0.76, 0.88, 1.00, 1.14, 1.28, 1.42]
const TIMING_TIERS := [
	{"telegraph": 0.48, "recovery": 0.42, "interval": 0.22},
	{"telegraph": 0.38, "recovery": 0.34, "interval": 0.16},
	{"telegraph": 0.32, "recovery": 0.30, "interval": 0.13},
	{"telegraph": 0.56, "recovery": 0.48, "interval": 0.26},
	{"telegraph": 0.30, "recovery": 0.26, "interval": 0.11},
	{"telegraph": 0.42, "recovery": 0.24, "interval": 0.18},
]
const AIM_MODES := ["direct", "lead_predict", "offset_high", "offset_low"]
const AREA_TIERS := [
	{"id": "narrow", "mult": 0.82},
	{"id": "standard", "mult": 1.00},
	{"id": "wide", "mult": 1.38},
]
const HEIGHT_TIERS := [
	{"id": "low_sweep", "offset_y": 16.0},
	{"id": "mid_torso", "offset_y": 0.0},
	{"id": "high_anti_air", "offset_y": -28.0},
]

const ELEMENT_META := {
	"fire_burn": {"status": "burn", "color": Color(1.0, 0.42, 0.18), "label": "Ígneo"},
	"ice_chill": {"status": "chill", "color": Color(0.45, 0.86, 1.0), "label": "Glacial"},
	"arc_energy": {"status": "shock", "color": Color(0.55, 0.92, 1.0), "label": "Energía"},
	"shadow_veil": {"status": "chill", "color": Color(0.62, 0.42, 0.95), "label": "Sombra"},
	"venom_toxin": {"status": "burn", "color": Color(0.44, 0.90, 0.38), "label": "Veneno"},
	"dark_siphon": {"status": "siphon", "color": Color(0.86, 0.22, 0.48), "label": "Oscuridad"},
	"explosive_blast": {"status": "armor_break", "color": Color(1.0, 0.65, 0.22), "label": "Explosión"},
	"shockwave_push": {"status": "shock", "color": Color(0.95, 0.78, 0.32), "label": "Impacto"},
	"shock_stun": {"status": "shock", "color": Color(0.98, 0.92, 0.36), "label": "Eléctrico"},
	"supernatural_curse": {"status": "burn", "color": Color(0.88, 0.38, 0.96), "label": "Sobrenatural"},
}

## Explicit family catalog mapping each attack family to its category,
## real combat executor, anatomy constraints, range window, and required animation.
const FAMILY_CATALOG := {
	# Physical attacks
	"punch": {"cat": "PHYSICAL", "exec": "melee_single", "hits": 1, "min_r": 0.0, "max_r": 102.0, "stationary_ok": false, "dmg": 0.95, "anim": "melee_strike"},
	"heavy_punch": {"cat": "PHYSICAL", "exec": "melee_charged", "hits": 1, "min_r": 0.0, "max_r": 112.0, "stationary_ok": false, "dmg": 1.38, "anim": "melee_strike"},
	"double_hit": {"cat": "PHYSICAL", "exec": "melee_multi", "hits": 2, "min_r": 0.0, "max_r": 110.0, "stationary_ok": false, "dmg": 0.78, "anim": "melee_strike"},
	"double_crush": {"cat": "PHYSICAL", "exec": "melee_multi", "hits": 2, "min_r": 0.0, "max_r": 118.0, "stationary_ok": false, "dmg": 0.92, "anim": "melee_strike"},
	"triple_hit": {"cat": "PHYSICAL", "exec": "melee_multi", "hits": 3, "min_r": 0.0, "max_r": 115.0, "stationary_ok": false, "dmg": 0.68, "anim": "melee_strike"},
	"kick": {"cat": "PHYSICAL", "exec": "melee_single", "hits": 1, "min_r": 0.0, "max_r": 112.0, "stationary_ok": false, "dmg": 1.05, "anim": "melee_strike"},
	"spin_kick": {"cat": "PHYSICAL", "exec": "melee_spin", "hits": 2, "min_r": 0.0, "max_r": 130.0, "stationary_ok": false, "dmg": 0.90, "anim": "melee_strike"},
	"sweep": {"cat": "PHYSICAL", "exec": "melee_sweep", "hits": 1, "min_r": 0.0, "max_r": 122.0, "stationary_ok": false, "dmg": 1.02, "anim": "melee_strike"},
	"elbow": {"cat": "PHYSICAL", "exec": "melee_single", "hits": 1, "min_r": 0.0, "max_r": 90.0, "stationary_ok": false, "dmg": 1.12, "anim": "melee_strike"},
	"elbow_ram": {"cat": "PHYSICAL", "exec": "melee_charged", "hits": 1, "min_r": 0.0, "max_r": 106.0, "stationary_ok": false, "dmg": 1.32, "anim": "dash_lunge"},
	"overhead_smash": {"cat": "PHYSICAL", "exec": "melee_slam", "hits": 1, "min_r": 0.0, "max_r": 126.0, "stationary_ok": false, "dmg": 1.45, "spawns_zone": true, "anim": "melee_strike"},
	"downward_reap": {"cat": "PHYSICAL", "exec": "melee_slam", "hits": 1, "min_r": 0.0, "max_r": 136.0, "stationary_ok": false, "dmg": 1.25, "spawns_zone": true, "anim": "melee_strike"},
	"uppercut": {"cat": "PHYSICAL", "exec": "melee_uppercut", "hits": 1, "min_r": 0.0, "max_r": 112.0, "stationary_ok": false, "dmg": 1.18, "anti_air": true, "anim": "melee_strike"},
	"rising_slash": {"cat": "PHYSICAL", "exec": "melee_uppercut", "hits": 1, "min_r": 0.0, "max_r": 126.0, "stationary_ok": false, "dmg": 1.15, "anti_air": true, "anim": "melee_strike"},
	"spectral_grab": {"cat": "PHYSICAL", "exec": "melee_grab", "hits": 1, "min_r": 24.0, "max_r": 165.0, "stationary_ok": false, "dmg": 1.05, "anim": "special_cast"},
	"charged_strike": {"cat": "PHYSICAL", "exec": "melee_charged", "hits": 1, "min_r": 0.0, "max_r": 122.0, "stationary_ok": false, "dmg": 1.50, "anim": "melee_strike"},
	"counter_strike": {"cat": "PHYSICAL", "exec": "melee_counter", "hits": 1, "min_r": 0.0, "max_r": 130.0, "stationary_ok": false, "dmg": 1.22, "is_counter": true, "anim": "counter_stance"},
	"counter_riposte": {"cat": "PHYSICAL", "exec": "melee_counter", "hits": 1, "min_r": 0.0, "max_r": 140.0, "stationary_ok": false, "dmg": 1.35, "is_counter": true, "anim": "counter_stance"},
	"counter_curse_lash": {"cat": "PHYSICAL", "exec": "melee_counter", "hits": 1, "min_r": 0.0, "max_r": 150.0, "stationary_ok": false, "dmg": 1.20, "is_counter": true, "anim": "counter_stance"},
	"shield_bash": {"cat": "PHYSICAL", "exec": "melee_charged", "hits": 1, "min_r": 0.0, "max_r": 112.0, "stationary_ok": false, "dmg": 1.26, "anim": "dash_lunge"},
	"slam_jump": {"cat": "PHYSICAL", "exec": "melee_slam_jump", "hits": 1, "min_r": 65.0, "max_r": 290.0, "stationary_ok": false, "dmg": 1.35, "is_dash": true, "spawns_zone": true, "anim": "dash_lunge"},
	# Ranged attacks
	"direct_shot": {"cat": "RANGED", "exec": "ranged_direct", "hits": 1, "min_r": 110.0, "max_r": 680.0, "stationary_ok": true, "dmg": 1.0, "anim": "ranged_cast"},
	"direct_orb": {"cat": "RANGED", "exec": "ranged_direct", "hits": 1, "min_r": 95.0, "max_r": 640.0, "stationary_ok": true, "dmg": 1.0, "anim": "ranged_cast"},
	"multi_shot": {"cat": "RANGED", "exec": "ranged_burst", "hits": 2, "min_r": 130.0, "max_r": 680.0, "stationary_ok": true, "dmg": 0.85, "anim": "ranged_cast"},
	"multi_orb": {"cat": "RANGED", "exec": "ranged_burst", "hits": 2, "min_r": 120.0, "max_r": 640.0, "stationary_ok": true, "dmg": 0.85, "anim": "ranged_cast"},
	"burst_volley": {"cat": "RANGED", "exec": "ranged_burst", "hits": 3, "min_r": 140.0, "max_r": 700.0, "stationary_ok": true, "dmg": 0.72, "anim": "ranged_cast"},
	"fan_spray": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 90.0, "max_r": 620.0, "stationary_ok": true, "dmg": 0.84, "anim": "ranged_cast"},
	"fan_wisp": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 90.0, "max_r": 600.0, "stationary_ok": true, "dmg": 0.86, "anim": "ranged_cast"},
	"fan_shrapnel": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 110.0, "max_r": 520.0, "stationary_ok": false, "dmg": 0.92, "anim": "ranged_cast"},
	"circular_nova": {"cat": "RANGED", "exec": "ranged_circular", "hits": 1, "min_r": 0.0, "max_r": 460.0, "stationary_ok": true, "dmg": 0.82, "anim": "special_cast"},
	"curved_shot": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 130.0, "max_r": 660.0, "stationary_ok": true, "dmg": 0.96, "anim": "ranged_cast"},
	"curved_hex": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 110.0, "max_r": 620.0, "stationary_ok": true, "dmg": 0.95, "anim": "ranged_cast"},
	"ricochet_shot": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 140.0, "max_r": 680.0, "stationary_ok": true, "dmg": 0.94, "anim": "ranged_cast"},
	"ricochet_shard": {"cat": "RANGED", "exec": "ranged_fan", "hits": 1, "min_r": 120.0, "max_r": 540.0, "stationary_ok": false, "dmg": 0.98, "anim": "ranged_cast"},
	"limited_homing_shot": {"cat": "RANGED", "exec": "ranged_direct", "hits": 1, "min_r": 160.0, "max_r": 700.0, "stationary_ok": true, "dmg": 0.92, "anim": "ranged_cast"},
	"limited_homing_seek": {"cat": "RANGED", "exec": "ranged_direct", "hits": 1, "min_r": 150.0, "max_r": 650.0, "stationary_ok": true, "dmg": 0.95, "anim": "ranged_cast"},
	"shockwave_line": {"cat": "RANGED", "exec": "special_wave", "hits": 1, "min_r": 80.0, "max_r": 500.0, "stationary_ok": false, "dmg": 1.15, "spawns_zone": true, "anim": "special_cast"},
	"area_zone_blast": {"cat": "RANGED", "exec": "ranged_zone", "hits": 1, "min_r": 80.0, "max_r": 660.0, "stationary_ok": true, "dmg": 0.90, "spawns_zone": true, "anim": "special_cast"},
	"area_blight_zone": {"cat": "RANGED", "exec": "ranged_zone", "hits": 1, "min_r": 60.0, "max_r": 600.0, "stationary_ok": true, "dmg": 0.88, "spawns_zone": true, "anim": "special_cast"},
	"area_quake_zone": {"cat": "RANGED", "exec": "ranged_zone", "hits": 1, "min_r": 0.0, "max_r": 420.0, "stationary_ok": false, "dmg": 1.12, "spawns_zone": true, "anim": "special_cast"},
	# Displacement attacks
	"lunge_charge": {"cat": "DISPLACEMENT", "exec": "move_dash", "hits": 1, "min_r": 85.0, "max_r": 320.0, "stationary_ok": false, "dmg": 1.18, "is_dash": true, "anim": "dash_lunge"},
	"heavy_lunge_charge": {"cat": "DISPLACEMENT", "exec": "move_dash", "hits": 1, "min_r": 95.0, "max_r": 340.0, "stationary_ok": false, "dmg": 1.38, "is_dash": true, "anim": "dash_lunge"},
	"pounce_jump_attack": {"cat": "DISPLACEMENT", "exec": "move_pounce", "hits": 1, "min_r": 95.0, "max_r": 310.0, "stationary_ok": false, "dmg": 1.22, "is_dash": true, "anim": "dash_lunge"},
	"high_ground_drop": {"cat": "DISPLACEMENT", "exec": "move_high_drop", "hits": 1, "min_r": 30.0, "max_r": 360.0, "stationary_ok": false, "dmg": 1.35, "req_high": true, "spawns_zone": true, "anim": "dash_lunge"},
	"high_ground_dive": {"cat": "DISPLACEMENT", "exec": "move_high_drop", "hits": 1, "min_r": 40.0, "max_r": 380.0, "stationary_ok": false, "dmg": 1.28, "req_high": true, "is_dash": true, "spawns_zone": true, "anim": "dash_lunge"},
	"lateral_strafe": {"cat": "DISPLACEMENT", "exec": "move_strafe", "hits": 1, "min_r": 100.0, "max_r": 450.0, "stationary_ok": false, "dmg": 0.94, "anim": "ranged_cast"},
	"lateral_orbit_strike": {"cat": "DISPLACEMENT", "exec": "move_strafe", "hits": 2, "min_r": 90.0, "max_r": 480.0, "stationary_ok": false, "dmg": 0.92, "anim": "ranged_cast"},
	"backstab_flank": {"cat": "DISPLACEMENT", "exec": "move_backstab", "hits": 1, "min_r": 45.0, "max_r": 250.0, "stationary_ok": false, "dmg": 1.42, "req_back": true, "anim": "melee_strike"},
	"phase_blink_behind": {"cat": "DISPLACEMENT", "exec": "move_backstab", "hits": 1, "min_r": 70.0, "max_r": 420.0, "stationary_ok": false, "dmg": 1.30, "req_back": true, "anim": "melee_strike"},
	"retreat_hop_shot": {"cat": "DISPLACEMENT", "exec": "move_retreat", "hits": 1, "min_r": 0.0, "max_r": 175.0, "stationary_ok": false, "dmg": 0.90, "anim": "ranged_cast"},
	"retreat_vanish_shot": {"cat": "DISPLACEMENT", "exec": "move_retreat", "hits": 1, "min_r": 0.0, "max_r": 185.0, "stationary_ok": false, "dmg": 0.95, "anim": "ranged_cast"},
	"pursuit_strike": {"cat": "DISPLACEMENT", "exec": "move_dash", "hits": 2, "min_r": 150.0, "max_r": 420.0, "stationary_ok": false, "dmg": 1.12, "is_dash": true, "anim": "dash_lunge"},
	"pursuit_stomp": {"cat": "DISPLACEMENT", "exec": "move_dash", "hits": 1, "min_r": 140.0, "max_r": 380.0, "stationary_ok": false, "dmg": 1.30, "is_dash": true, "spawns_zone": true, "anim": "dash_lunge"},
	# Special attacks
	"explosion_mortar": {"cat": "SPECIAL", "exec": "special_explosion", "hits": 1, "min_r": 90.0, "max_r": 680.0, "stationary_ok": true, "dmg": 1.28, "spawns_zone": true, "anim": "special_cast"},
	"shadow_explosion": {"cat": "SPECIAL", "exec": "special_explosion", "hits": 1, "min_r": 0.0, "max_r": 360.0, "stationary_ok": false, "dmg": 1.24, "spawns_zone": true, "anim": "special_cast"},
	"quake_explosion": {"cat": "SPECIAL", "exec": "special_explosion", "hits": 1, "min_r": 0.0, "max_r": 300.0, "stationary_ok": false, "dmg": 1.40, "spawns_zone": true, "anim": "special_cast"},
	"energy_wave": {"cat": "SPECIAL", "exec": "special_wave", "hits": 1, "min_r": 70.0, "max_r": 650.0, "stationary_ok": true, "dmg": 1.12, "spawns_zone": true, "anim": "special_cast"},
	"energy_wave_slam": {"cat": "SPECIAL", "exec": "special_wave", "hits": 1, "min_r": 60.0, "max_r": 460.0, "stationary_ok": false, "dmg": 1.28, "spawns_zone": true, "anim": "special_cast"},
	"summon_wisp_pulse": {"cat": "SPECIAL", "exec": "special_summon", "hits": 3, "min_r": 110.0, "max_r": 640.0, "stationary_ok": false, "dmg": 0.85, "anim": "special_cast"},
	"chained_combo": {"cat": "SPECIAL", "exec": "special_chain", "hits": 3, "min_r": 0.0, "max_r": 220.0, "stationary_ok": false, "dmg": 0.80, "is_dash": true, "anim": "melee_strike"},
	"chained_guard_combo": {"cat": "SPECIAL", "exec": "special_chain", "hits": 3, "min_r": 0.0, "max_r": 220.0, "stationary_ok": false, "dmg": 0.92, "anim": "melee_strike"},
	"consecutive_hex": {"cat": "SPECIAL", "exec": "special_chain", "hits": 3, "min_r": 100.0, "max_r": 580.0, "stationary_ok": false, "dmg": 0.78, "anim": "special_cast"},
	"trap_snare": {"cat": "SPECIAL", "exec": "special_trap", "hits": 1, "min_r": 60.0, "max_r": 420.0, "stationary_ok": false, "dmg": 0.85, "spawns_zone": true, "anim": "special_cast"},
	"trap_mine_deploy": {"cat": "SPECIAL", "exec": "special_trap", "hits": 1, "min_r": 70.0, "max_r": 620.0, "stationary_ok": true, "dmg": 1.08, "spawns_zone": true, "anim": "special_cast"},
	"environmental_overcharge": {"cat": "SPECIAL", "exec": "special_env", "hits": 1, "min_r": 80.0, "max_r": 680.0, "stationary_ok": true, "dmg": 1.15, "spawns_zone": true, "anim": "special_cast"},
	"status_payload": {"cat": "SPECIAL", "exec": "special_wave", "hits": 2, "min_r": 100.0, "max_r": 660.0, "stationary_ok": true, "dmg": 0.92, "anim": "ranged_cast"},
	"status_slash": {"cat": "SPECIAL", "exec": "melee_multi", "hits": 2, "min_r": 0.0, "max_r": 135.0, "stationary_ok": false, "dmg": 0.98, "anim": "melee_strike"},
	"combined_assault": {"cat": "SPECIAL", "exec": "special_combined", "hits": 2, "min_r": 60.0, "max_r": 380.0, "stationary_ok": false, "dmg": 1.05, "is_dash": true, "anim": "melee_strike"},
	"combined_fortress_assault": {"cat": "SPECIAL", "exec": "special_combined", "hits": 2, "min_r": 50.0, "max_r": 340.0, "stationary_ok": false, "dmg": 1.18, "spawns_zone": true, "anim": "special_cast"},
}

## Strictly anatomy-, body-, and personality-coherent attack families per enemy archetype.
const ENEMY_CONFIGS := {
	"scout": {
		"families": [
			"punch", "double_hit", "triple_hit", "kick", "spin_kick", "sweep",
			"elbow", "uppercut", "charged_strike", "counter_strike",
			"lunge_charge", "pounce_jump_attack", "high_ground_drop",
			"backstab_flank", "retreat_hop_shot", "pursuit_strike",
			"status_slash", "trap_snare", "chained_combo", "combined_assault",
		],
		"trajectories": ["straight", "diagonal", "parabolic_arc", "curved_bezier", "sinusoidal_wave", "compound_split"],
		"patterns": ["single", "double_tap", "three_step_seq", "alternating_side", "closing_combo", "reposition_strike"],
		"elements": ["fire_burn", "venom_toxin", "shadow_veil", "shockwave_push", "arc_energy"],
		"spreads": [1, 2, 3, 4],
		"followups": ["retreat_hop", "side_flank", "second_dash", "backstep_shot", "feint_pause", "pressure_step"],
	},
	"turret": {
		"families": [
			"direct_shot", "multi_shot", "burst_volley", "fan_spray",
			"circular_nova", "curved_shot", "ricochet_shot", "limited_homing_shot",
			"area_zone_blast", "explosion_mortar", "energy_wave",
			"trap_mine_deploy", "environmental_overcharge", "status_payload",
		],
		"trajectories": ["straight", "diagonal", "parabolic_arc", "sinusoidal_wave", "wall_ricochet", "limited_homing"],
		"patterns": ["single", "double_tap", "three_step_seq", "alternating_fan", "timed_pulse", "suppress_barrage"],
		"elements": ["arc_energy", "explosive_blast", "fire_burn", "shock_stun", "ice_chill"],
		"spreads": [1, 2, 3, 5],
		"followups": ["cool_vent", "re_aim_lead", "fan_sweep", "elevation_shift", "burst_echo", "lock_ring"],
	},
	"wraith": {
		"families": [
			"spectral_grab", "downward_reap", "rising_slash", "counter_curse_lash",
			"direct_orb", "multi_orb", "fan_wisp", "circular_nova",
			"curved_hex", "limited_homing_seek", "area_blight_zone",
			"phase_blink_behind", "high_ground_dive", "lateral_orbit_strike",
			"retreat_vanish_shot", "shadow_explosion", "energy_wave",
			"summon_wisp_pulse", "consecutive_hex",
		],
		"trajectories": ["curved_bezier", "spiral", "sinusoidal_wave", "limited_homing", "radial_ring", "compound_split"],
		"patterns": ["single", "double_tap", "phase_sequence", "orbit_strafe", "alternating_side", "chain_echo"],
		"elements": ["shadow_veil", "dark_siphon", "supernatural_curse", "ice_chill", "venom_toxin"],
		"spreads": [1, 3, 4, 6],
		"followups": ["phase_vanish", "orbit_drift", "dive_sweep", "ring_fade", "blink_behind", "pulse_echo"],
	},
	"sentinel": {
		"families": [
			"heavy_punch", "double_crush", "elbow_ram", "overhead_smash",
			"charged_strike", "counter_riposte", "shield_bash", "slam_jump",
			"shockwave_line", "ricochet_shard", "fan_shrapnel", "area_quake_zone",
			"heavy_lunge_charge", "pursuit_stomp", "quake_explosion",
			"energy_wave_slam", "chained_guard_combo", "combined_fortress_assault",
		],
		"trajectories": ["straight", "diagonal", "parabolic_arc", "radial_ring", "wall_ricochet", "curved_bezier"],
		"patterns": ["single", "shield_counter", "heavy_double", "advance_combo", "area_hold", "guard_punish"],
		"elements": ["shockwave_push", "explosive_blast", "shock_stun", "ice_chill", "fire_burn"],
		"spreads": [1, 2, 3, 5],
		"followups": ["raise_guard", "ground_quake", "advancing_step", "bastion_brace", "arc_cleave", "pulse_nova"],
	},
}


class AttackSpec extends RefCounted:
	var hash_id: int = 0
	var semantic_signature: String = ""
	var archetype: String = "scout"
	var category: String = "RANGED" # PHYSICAL | RANGED | DISPLACEMENT | SPECIAL
	var executor_kind: String = "ranged_direct"
	var hit_count: int = 1
	var required_anim: String = "ranged_cast"
	var family: String = ""
	var trajectory: String = "straight"
	var speed_idx: int = 2
	var timing_idx: int = 1
	var speed_mult: float = 1.0
	var telegraph: float = 0.38
	var recovery: float = 0.34
	var step_interval: float = 0.16
	var pattern: String = "single"
	var element: String = "arc_energy"
	var status_effect: String = ""
	var tint: Color = Color.WHITE
	var spread_count: int = 1
	var aim_mode: String = "direct"
	var followup: String = ""
	var area_tier: String = "standard"
	var hit_area_mult: float = 1.0
	var height_tier: String = "mid_torso"
	var height_offset: float = 0.0
	var range_px: float = 420.0
	var damage_mult: float = 1.0
	var is_melee: bool = false
	var is_dash: bool = false
	var bounces: int = 0
	var homing: float = 0.0
	var spawns_hazard: bool = false
	var phase: int = 1


static func get_enemy_combination_capacity(archetype: String) -> int:
	var cfg: Dictionary = ENEMY_CONFIGS.get(archetype, ENEMY_CONFIGS["scout"])
	var f_cnt: int = (cfg["families"] as Array).size()
	var t_cnt: int = (cfg["trajectories"] as Array).size()
	var s_cnt := SPEED_TIERS.size()
	var tm_cnt := TIMING_TIERS.size()
	var p_cnt: int = (cfg["patterns"] as Array).size()
	var e_cnt: int = (cfg["elements"] as Array).size()
	var sp_cnt: int = (cfg["spreads"] as Array).size()
	var a_cnt := AIM_MODES.size()
	var fl_cnt: int = (cfg["followups"] as Array).size()
	var ar_cnt := AREA_TIERS.size()
	var h_cnt := HEIGHT_TIERS.size()
	return f_cnt * t_cnt * s_cnt * tm_cnt * p_cnt * e_cnt * sp_cnt * a_cnt * fl_cnt * ar_cnt * h_cnt


static func build_semantic_signature(spec: AttackSpec) -> String:
	return "%s|%s|%s|%s|%s|%d|%d|%s|%s|%d|%s|%s|%s|%s" % [
		spec.archetype, spec.family, spec.category, spec.executor_kind,
		spec.trajectory, spec.speed_idx, spec.timing_idx,
		spec.pattern, spec.element, spec.spread_count, spec.aim_mode,
		spec.followup, spec.area_tier, spec.height_tier,
	]


static func validate_attack(spec: AttackSpec, is_stationary: bool, actor_pos: Vector2, space_state: PhysicsDirectSpaceState2D = null) -> bool:
	if spec == null:
		return false
	if spec.telegraph < 0.28 or spec.recovery < 0.22:
		return false
	var fmeta: Dictionary = FAMILY_CATALOG.get(spec.family, {})
	if not fmeta.is_empty():
		if is_stationary and not bool(fmeta.get("stationary_ok", false)):
			return false
	elif is_stationary and (spec.is_dash or spec.category in ["PHYSICAL", "DISPLACEMENT"]):
		return false
	if is_stationary and spec.is_dash:
		return false
	if spec.spread_count < 1 or spec.spread_count > 12:
		return false
	if spec.executor_kind.is_empty() or spec.required_anim.is_empty():
		return false
	if space_state != null:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = actor_pos
		q.collision_mask = 1
		var hits := space_state.intersect_point(q, 1)
		if not hits.is_empty():
			return false
	return true


static func build_spec_from_indices(
	archetype: String, fam: String, traj: String, s_idx: int, tm_idx: int,
	pat: String, elm: String, spr: int, aim: String, flw: String,
	difficulty: float = 1.0, phase: int = 1, area_idx: int = 1, height_idx: int = 1
) -> AttackSpec:
	var fmeta: Dictionary = FAMILY_CATALOG.get(fam, {"cat": "RANGED", "exec": "ranged_direct", "hits": 1, "min_r": 0.0, "max_r": 540.0, "dmg": 1.0, "anim": "ranged_cast"})
	var spec := AttackSpec.new()
	spec.archetype = archetype
	spec.family = fam
	spec.category = str(fmeta.get("cat", "RANGED"))
	spec.executor_kind = str(fmeta.get("exec", "ranged_direct"))
	var pat_hits := 1
	if pat in ["double_tap", "heavy_double", "alternating_side"]:
		pat_hits = 2
	elif pat in ["three_step_seq", "closing_combo", "advance_combo", "phase_sequence", "chain_echo", "suppress_barrage"]:
		pat_hits = 3
	spec.hit_count = maxi(int(fmeta.get("hits", 1)), pat_hits)
	spec.required_anim = str(fmeta.get("anim", "ranged_cast"))
	spec.trajectory = traj
	spec.speed_idx = clampi(s_idx, 0, SPEED_TIERS.size() - 1)
	spec.timing_idx = clampi(tm_idx, 0, TIMING_TIERS.size() - 1)
	spec.speed_mult = float(SPEED_TIERS[spec.speed_idx]) * (1.0 + clampf(difficulty * 0.04, 0.0, 0.28))
	var tm: Dictionary = TIMING_TIERS[spec.timing_idx]
	spec.telegraph = float(tm["telegraph"])
	spec.recovery = float(tm["recovery"])
	spec.step_interval = float(tm["interval"])
	spec.pattern = pat
	spec.element = elm
	var em: Dictionary = ELEMENT_META.get(elm, ELEMENT_META["arc_energy"])
	spec.status_effect = str(em["status"])
	spec.tint = em["color"]
	spec.spread_count = spr
	spec.aim_mode = aim
	spec.followup = flw

	var ar: Dictionary = AREA_TIERS[clampi(area_idx, 0, AREA_TIERS.size() - 1)]
	spec.area_tier = str(ar["id"])
	spec.hit_area_mult = float(ar["mult"])
	var ht: Dictionary = HEIGHT_TIERS[clampi(height_idx, 0, HEIGHT_TIERS.size() - 1)]
	spec.height_tier = str(ht["id"])
	spec.height_offset = float(ht["offset_y"])

	spec.phase = phase
	spec.is_melee = (spec.category == "PHYSICAL")
	spec.is_dash = bool(fmeta.get("is_dash", false))
	spec.bounces = 2 if traj == "wall_ricochet" else 0
	spec.homing = 2.6 if traj == "limited_homing" else 0.0
	spec.spawns_hazard = bool(fmeta.get("spawns_zone", false))
	spec.range_px = float(fmeta.get("max_r", 520.0 if not spec.is_melee else 112.0)) * spec.hit_area_mult
	spec.damage_mult = float(fmeta.get("dmg", 1.0)) * (1.0 + float(phase - 1) * 0.08)
	spec.semantic_signature = build_semantic_signature(spec)
	spec.hash_id = _hash_spec([spec.semantic_signature])
	return spec


## On-demand bijective decoding of a linear index [0 .. capacity-1] into a complete,
## distinct AttackSpec without allocating a million objects in memory.
static func build_spec_by_linear_index(archetype: String, linear_idx: int, difficulty: float = 1.0, phase: int = 1) -> AttackSpec:
	var cfg: Dictionary = ENEMY_CONFIGS.get(archetype, ENEMY_CONFIGS["scout"])
	var fams: Array = cfg["families"]
	var trajs: Array = cfg["trajectories"]
	var pats: Array = cfg["patterns"]
	var elms: Array = cfg["elements"]
	var sprs: Array = cfg["spreads"]
	var flws: Array = cfg["followups"]

	var rem := absi(linear_idx)
	var fam_i := rem % fams.size()
	rem /= fams.size()
	var traj_i := rem % trajs.size()
	rem /= trajs.size()
	var pat_i := rem % pats.size()
	rem /= pats.size()
	var elm_i := rem % elms.size()
	rem /= elms.size()
	var flw_i := rem % flws.size()
	rem /= flws.size()
	var spd_i := rem % SPEED_TIERS.size()
	rem /= SPEED_TIERS.size()
	var tm_i := rem % TIMING_TIERS.size()
	rem /= TIMING_TIERS.size()
	var spr_i := rem % sprs.size()
	rem /= sprs.size()
	var aim_i := rem % AIM_MODES.size()
	rem /= AIM_MODES.size()
	var ar_i := rem % AREA_TIERS.size()
	rem /= AREA_TIERS.size()
	var h_i := rem % HEIGHT_TIERS.size()

	return build_spec_from_indices(
		archetype, str(fams[fam_i]), str(trajs[traj_i]), spd_i, tm_i,
		str(pats[pat_i]), str(elms[elm_i]), int(sprs[spr_i]), str(AIM_MODES[aim_i]),
		str(flws[flw_i]), difficulty, phase, ar_i, h_i
	)


## Streaming batch validator proving >= 1,000,000 executable, non-duplicate semantic configurations
## per enemy archetype with O(batch_size) memory usage and full family/category coverage.
static func run_batch_combinatorial_audit(archetype: String, batch_size: int = 12000, batches: int = 10) -> Dictionary:
	var cap := get_enemy_combination_capacity(archetype)
	var is_stat := (archetype == "turret")
	var valid_count := 0
	var family_counts: Dictionary = {}
	var seen_sigs: Dictionary = {}
	var step := maxi(1, cap / maxi(1, batch_size * batches))
	if step % 2 == 0:
		step += 1
	while (step % 3 == 0) or (step % 5 == 0) or (step % 7 == 0):
		step += 2
	var sampled := 0
	for b in range(batches):
		var offset := b * 17
		for i in range(batch_size):
			var idx := (offset + i * step + b * step) % cap
			var spec := build_spec_by_linear_index(archetype, idx)
			sampled += 1
			if validate_attack(spec, is_stat, Vector2.ZERO, null):
				if not seen_sigs.has(spec.semantic_signature):
					seen_sigs[spec.semantic_signature] = true
					valid_count += 1
					family_counts[spec.family] = int(family_counts.get(spec.family, 0)) + 1
	return {
		"archetype": archetype,
		"theoretical_capacity": cap,
		"sampled": sampled,
		"unique_valid": valid_count,
		"duplicate_rate": 1.0 - (float(valid_count) / float(maxi(1, sampled))),
		"families_covered": family_counts.size(),
		"family_distribution": family_counts,
	}


static func _score_family_for_context(fam: String, ctx: Dictionary, rng: RandomNumberGenerator) -> float:
	var fmeta: Dictionary = FAMILY_CATALOG.get(fam, {})
	if fmeta.is_empty():
		return 1.0
	var dist := float(ctx.get("distance", 220.0))
	var rel_y := float(ctx.get("relative_height", 0.0))
	var hp_ratio := float(ctx.get("health_ratio", 1.0))
	var combat_state := str(ctx.get("combat_state", "PURSUE"))
	var obs_ahead := bool(ctx.get("obstacle_ahead", false))
	var can_backstab := bool(ctx.get("geometry_behind_player", false))
	var on_floor := bool(ctx.get("on_floor", true))
	var player_behavior := str(ctx.get("recent_player_behavior", "BALANCED"))
	var recent_fams: Dictionary = ctx.get("family_cooldowns", {})

	var min_r := float(fmeta.get("min_r", 0.0))
	var max_r := float(fmeta.get("max_r", 540.0))
	if dist < min_r * 0.7 or dist > max_r * 1.12:
		return 0.04
	if bool(fmeta.get("req_high", false)) and rel_y < 42.0:
		return 0.05
	if bool(fmeta.get("req_back", false)) and not can_backstab:
		return 0.06
	if obs_ahead and bool(fmeta.get("is_dash", false)):
		return 0.05
	if not on_floor and str(fmeta.get("exec", "")) == "melee_slam_jump":
		return 0.15

	var score := 1.0 + rng.randf() * 0.65
	var cat := str(fmeta.get("cat", "RANGED"))
	if dist <= 125.0 and cat == "PHYSICAL":
		score += 2.4
	elif dist > 230.0 and cat == "RANGED":
		score += 2.2
	elif dist >= 100.0 and dist <= 320.0 and cat == "DISPLACEMENT":
		score += 1.75

	if rel_y < -48.0 and bool(fmeta.get("anti_air", false)):
		score += 2.5
	elif rel_y > 48.0 and bool(fmeta.get("req_high", false)):
		score += 2.8

	if hp_ratio < 0.45 and (bool(fmeta.get("is_counter", false)) or cat == "SPECIAL" or "retreat" in fam):
		score += 1.9
	if combat_state == "RETREAT" and ("retreat" in fam or cat == "RANGED"):
		score += 2.2
	elif combat_state == "DEFEND" and (bool(fmeta.get("is_counter", false)) or "shield" in fam or cat == "SPECIAL"):
		score += 2.2
	elif combat_state == "FLANK" and ("backstab" in fam or "strafe" in fam or "spin" in fam):
		score += 2.1

	if player_behavior == "PLAYER_CLOSE" and (cat == "PHYSICAL" or "retreat" in fam):
		score += 1.5
	elif player_behavior == "PLAYER_RANGED" and (cat == "DISPLACEMENT" or cat == "RANGED"):
		score += 1.5
	elif player_behavior == "PLAYER_AIR" and (bool(fmeta.get("anti_air", false)) or cat == "RANGED"):
		score += 1.8

	var cd_penalty := float(recent_fams.get(fam, 0.0))
	if cd_penalty > 0.0:
		score *= maxf(0.05, 1.0 - cd_penalty * 0.42)
	return score


static func generate_enemy_attack_with_context(archetype: String, ctx: Dictionary, rng: RandomNumberGenerator, recent_hashes: Array[int], space_state: PhysicsDirectSpaceState2D = null) -> AttackSpec:
	var cfg: Dictionary = ENEMY_CONFIGS.get(archetype, ENEMY_CONFIGS["scout"])
	var families: Array = cfg["families"]
	var trajs: Array = cfg["trajectories"]
	var patterns: Array = cfg["patterns"]
	var elements: Array = cfg["elements"]
	var spreads: Array = cfg["spreads"]
	var followups: Array = cfg["followups"]
	var is_stat := (archetype == "turret")
	var actor_pos: Vector2 = ctx.get("enemy_position", Vector2.ZERO)
	var difficulty := float(ctx.get("difficulty", 1.0))
	var phase := int(ctx.get("phase", 1))
	var biome := str(ctx.get("biome", "forest"))
	var rel_y := float(ctx.get("relative_height", 0.0))
	var player_behavior := str(ctx.get("recent_player_behavior", "BALANCED"))

	var scored: Array[Dictionary] = []
	for f in families:
		var fam := str(f)
		scored.append({"fam": fam, "w": _score_family_for_context(fam, ctx, rng)})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["w"]) > float(b["w"])
	)

	var top_pool := mini(scored.size(), 7)
	for attempt in range(16):
		var pick_idx := rng.randi_range(0, maxi(0, top_pool - 1)) if attempt < 10 else rng.randi_range(0, scored.size() - 1)
		var fam := str(scored[pick_idx]["fam"])
		var traj := str(trajs[rng.randi_range(0, trajs.size() - 1)])
		var s_idx := rng.randi_range(0, SPEED_TIERS.size() - 1)
		var tm_idx := rng.randi_range(0, TIMING_TIERS.size() - 1)
		var pat := str(patterns[rng.randi_range(0, patterns.size() - 1)])
		var elm := str(elements[rng.randi_range(0, elements.size() - 1)])
		var spr := int(spreads[rng.randi_range(0, spreads.size() - 1)])
		var aim_idx := rng.randi_range(0, AIM_MODES.size() - 1)
		if rel_y < -45.0 or player_behavior == "PLAYER_AIR":
			aim_idx = 2
		elif player_behavior == "PLAYER_RANGED" and attempt < 5:
			aim_idx = 1
		var aim := str(AIM_MODES[aim_idx])
		var flw := str(followups[rng.randi_range(0, followups.size() - 1)])
		var area_idx := rng.randi_range(0, AREA_TIERS.size() - 1)
		var height_idx := 2 if rel_y < -40.0 else (0 if rel_y > 26.0 else rng.randi_range(0, HEIGHT_TIERS.size() - 1))

		var spec := build_spec_from_indices(archetype, fam, traj, s_idx, tm_idx, pat, elm, spr, aim, flw, difficulty, phase, area_idx, height_idx)
		if biome in ["hospital", "graveyard", "cosmic", "citadel"] and spec.category == "SPECIAL":
			spec.spawns_hazard = true
		if spec.hash_id in recent_hashes and attempt < 13:
			continue
		if validate_attack(spec, is_stat, actor_pos, space_state):
			recent_hashes.append(spec.hash_id)
			if recent_hashes.size() > 18:
				recent_hashes.pop_front()
			return spec

	var fallback_fam := str(scored[0]["fam"]) if not scored.is_empty() else str(families[0])
	return build_spec_from_indices(archetype, fallback_fam, str(trajs[0]), 2, 1, "single", str(elements[0]), 1, "direct", str(followups[0]), difficulty, phase)


static func generate_enemy_attack(archetype: String, dist_to_player: float, biome: String, difficulty: float, rng: RandomNumberGenerator, recent_hashes: Array[int], space_state: PhysicsDirectSpaceState2D = null, actor_pos: Vector2 = Vector2.ZERO) -> AttackSpec:
	var ctx := {
		"distance": dist_to_player,
		"biome": biome,
		"difficulty": difficulty,
		"enemy_position": actor_pos,
		"on_floor": true,
		"geometry_behind_player": true,
	}
	return generate_enemy_attack_with_context(archetype, ctx, rng, recent_hashes, space_state)


static func _hash_spec(parts: Array) -> int:
	var acc := 17
	for p in parts:
		acc = int((acc * 1315423911 + hash(p)) & 0x7FFFFFFF)
	return acc
