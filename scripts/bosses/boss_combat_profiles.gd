class_name BossCombatProfiles
extends RefCounted

## Exclusive per-boss combat identities, multi-phase transitions (3-4 phases),
## phase-gated signature moves, observable player-behavior adaptation tracker,
## and procedural attack generator guaranteeing >= 10,000,000 legally distinct
## attack configurations per boss across all 10 main + 5 secret bosses.

## Maps each boss family keyword/name to its real combat executor in boss.gd
const BOSS_FAMILY_EXECUTOR_MAP := {
	# boss_1 (Guardián del Bosque)
	"root_slam": "boss_slam", "spore_fan": "boss_barrage", "thorn_rain": "boss_zone",
	"canopy_pounce": "boss_charge", "vine_snare": "boss_vortex", "bark_barrage": "boss_barrage",
	"ancient_sweep": "boss_slam", "forest_wrath": "boss_combo",
	# boss_2 (Leviatán)
	"hydro_jet": "boss_beam", "abyss_wave": "boss_barrage", "whirlpool_pull": "boss_vortex",
	"harpoon_ricochet": "boss_barrage", "tide_slam": "boss_slam", "bubble_mine": "boss_zone",
	"flood_sweep": "boss_beam", "maelstrom_nova": "boss_ring",
	# boss_3 (Minero Colosal)
	"anvil_smash": "boss_slam", "stalactite_drop": "boss_zone", "drill_charge": "boss_charge",
	"ore_shrapnel": "boss_barrage", "seismic_fissure": "boss_slam", "rail_toss": "boss_barrage",
	"iron_bastion": "boss_ring", "cavern_collapse": "boss_combo",
	# boss_4 (Doctor Sin Rostro)
	"phantom_scalpel": "boss_barrage", "panic_gas": "boss_zone", "syringe_fan": "boss_barrage",
	"blink_ambush": "boss_charge", "nerve_shock": "boss_beam", "trauma_pulse": "boss_vortex",
	"quarantine_ring": "boss_ring", "surgical_flurry": "boss_combo",
	# boss_5 (Titán Mecánico)
	"crimson_laser": "boss_beam", "seeker_missiles": "boss_barrage", "thermal_overdrive": "boss_zone",
	"gatling_sweep": "boss_barrage", "plasma_mortar": "boss_zone", "ion_shield": "boss_ring",
	"furnace_ring": "boss_ring", "core_meltdown": "boss_combo",
	# boss_6 (Bestia Sepultada)
	"tomb_claw": "boss_slam", "wraith_howl": "boss_vortex", "crypt_scythe": "boss_beam",
	"mist_vanish": "boss_charge", "grave_eruption": "boss_zone", "soul_siphon": "boss_vortex",
	"spectral_flock": "boss_summon", "nightmare_cleave": "boss_combo",
	# boss_7 (Caballero de las Cadenas)
	"sacred_chains": "boss_vortex", "oath_sentence": "boss_beam", "radiant_cross": "boss_ring",
	"halberd_arc": "boss_slam", "sanctuary_pillar": "boss_zone", "penance_cage": "boss_zone",
	"zeal_charge": "boss_charge", "cathedral_judgment": "boss_combo",
	# boss_8 (Rey de Hielo)
	"glacial_lance": "boss_beam", "blizzard_gale": "boss_vortex", "permafrost_ring": "boss_ring",
	"icicle_barrage": "boss_zone", "zero_armor": "boss_ring", "frost_mirror": "boss_summon",
	"avalanche_surge": "boss_charge", "absolute_zero": "boss_combo",
	# boss_9 (General de los Caídos)
	"cross_slash": "boss_slam", "fallen_volley": "boss_barrage", "artillery_rain": "boss_zone",
	"echo_charge": "boss_charge", "tactical_feint": "boss_charge", "shield_breaker": "boss_slam",
	"banner_rally": "boss_summon", "warlord_execution": "boss_combo",
	# boss_10 (Vane, Señor del Bucle)
	"chrono_blade": "boss_slam", "reality_rift": "boss_zone", "time_rewind_orb": "boss_barrage",
	"eclipse_spiral": "boss_ring", "loop_paradox": "boss_summon", "gravity_collapse": "boss_vortex",
	"dimensional_dash": "boss_charge", "temporal_singularity": "boss_combo",
	# secret_boss_1 (Custodio de Cintas)
	"sonic_wave": "boss_beam", "tape_lash": "boss_slam", "memory_wipe": "boss_zone",
	"static_ring": "boss_ring", "resonance_beam": "boss_beam", "echo_split": "boss_summon",
	"reel_snare": "boss_vortex", "archive_overload": "boss_combo",
	# secret_boss_2 (Especimen Cero)
	"mutant_claw": "boss_slam", "acid_spit": "boss_barrage", "bio_surge": "boss_charge",
	"leap_maul": "boss_charge", "tendril_whip": "boss_vortex", "blood_frenzy": "boss_slam",
	"spore_burst": "boss_zone", "apex_devour": "boss_combo",
	# secret_boss_3 (Conductor Espectral)
	"steam_blast": "boss_zone", "phantom_charge": "boss_charge", "rail_spike": "boss_barrage",
	"furnace_wave": "boss_beam", "whistle_shock": "boss_ring", "coal_bomb": "boss_zone",
	"carriage_sweep": "boss_slam", "midnight_express": "boss_combo",
	# secret_boss_4 (Sombra del Pasado)
	"mirror_combo": "boss_slam", "eclipse_counter": "boss_vortex", "shadow_dash": "boss_charge",
	"afterimage_volley": "boss_summon", "blade_tempest": "boss_ring", "memory_break": "boss_beam",
	"duel_lunge": "boss_charge", "true_reflection": "boss_combo",
	# secret_boss_5 (Hacedor del Bucle, Forma Real)
	"cosmos_fracture": "boss_zone", "void_horizon": "boss_vortex", "astral_spears": "boss_barrage",
	"eclipse_judgment": "boss_beam", "loop_convergence": "boss_summon", "stellar_collapse": "boss_ring",
	"timeless_blink": "boss_charge", "omega_unmaking": "boss_combo",
}

const BOSS_PROFILES := {
	"boss_1": {
		"personality": "Guardián ancestral protector del bosque corrupto",
		"combat_style": "Emboscadas botánicas y control de terreno con raíces y esporas",
		"movement_style": "canopy_leap",
		"preferred_distance": "mid",
		"vulnerability": "burn",
		"max_phases": 3,
		"families": ["root_slam", "spore_fan", "thorn_rain", "canopy_pounce", "vine_snare", "bark_barrage", "ancient_sweep", "forest_wrath"],
		"trajectories": ["parabolic_arc", "sinusoidal_wave", "curved_bezier", "radial_ring", "diagonal", "straight", "wall_ricochet", "compound_split"],
		"patterns": ["single", "triple_root_wave", "alternating_spore", "leap_and_volley", "thorn_curtain", "combo_cascade", "closing_snare", "canopy_cycle"],
		"elements": ["venom_toxin", "fire_burn", "shockwave_push", "shadow_veil", "supernatural_curse", "explosive_blast"],
		"spreads": [1, 2, 3, 5, 7],
		"arena_mechanics": ["falling_spores", "rising_roots", "pollen_cloud", "branch_ricochet", "snare_zone"],
	},
	"boss_2": {
		"personality": "Bestia abisal implacable de las Mareas",
		"combat_style": "Chorros hidráulicos de alta velocidad, rebotes y corrientes de arrastre",
		"movement_style": "tidal_surge",
		"preferred_distance": "long",
		"vulnerability": "shock",
		"max_phases": 3,
		"families": ["hydro_jet", "abyss_wave", "whirlpool_pull", "harpoon_ricochet", "tide_slam", "bubble_mine", "flood_sweep", "maelstrom_nova"],
		"trajectories": ["straight", "wall_ricochet", "sinusoidal_wave", "spiral", "curved_bezier", "radial_ring", "diagonal", "limited_homing"],
		"patterns": ["single", "pressurized_double", "wave_echo", "ricochet_cross", "whirlpool_combo", "tide_cascade", "surge_dash", "abyss_ring"],
		"elements": ["ice_chill", "arc_energy", "shockwave_push", "dark_siphon", "venom_toxin", "explosive_blast"],
		"spreads": [1, 3, 4, 6, 8],
		"arena_mechanics": ["current_push", "geyser_column", "ricochet_wall", "undertow_pull", "depth_burst"],
	},
	"boss_3": {
		"personality": "Autómata colosal obsesionado con excavar las Minas del Silencio",
		"combat_style": "Impactos sísmicos pesados, derrumbes desde el techo y barrena blindada",
		"movement_style": "armored_stomp",
		"preferred_distance": "close",
		"vulnerability": "armor_break",
		"max_phases": 3,
		"families": ["anvil_smash", "stalactite_drop", "drill_charge", "ore_shrapnel", "seismic_fissure", "rail_toss", "iron_bastion", "cavern_collapse"],
		"trajectories": ["straight", "parabolic_arc", "diagonal", "radial_ring", "wall_ricochet", "compound_split", "curved_bezier", "sinusoidal_wave"],
		"patterns": ["single", "double_slam", "stomp_and_drop", "drill_sequence", "quake_cascade", "bastion_punish", "shrapnel_burst", "collapse_finale"],
		"elements": ["explosive_blast", "shockwave_push", "fire_burn", "shock_stun", "arc_energy", "shadow_veil"],
		"spreads": [1, 2, 4, 5, 8],
		"arena_mechanics": ["ceiling_stalactite", "floor_fissure", "dust_screen", "spark_ricochet", "shock_pillar"],
	},
	"boss_4": {
		"personality": "Cirujano desquiciado de San Vesper que manipula el pánico clínico",
		"combat_style": "Desapariciones súbitas, bisturís teledirigidos y nubes somníferas",
		"movement_style": "clinic_blink",
		"preferred_distance": "mid",
		"vulnerability": "chill",
		"max_phases": 3,
		"families": ["phantom_scalpel", "panic_gas", "syringe_fan", "blink_ambush", "nerve_shock", "trauma_pulse", "quarantine_ring", "surgical_flurry"],
		"trajectories": ["limited_homing", "curved_bezier", "spiral", "diagonal", "straight", "compound_split", "sinusoidal_wave", "radial_ring"],
		"patterns": ["single", "blink_scalpel", "anesthesia_seq", "triple_incision", "phantom_echo", "gas_containment", "ambush_flurry", "panic_overload"],
		"elements": ["venom_toxin", "shock_stun", "shadow_veil", "dark_siphon", "supernatural_curse", "arc_energy"],
		"spreads": [1, 2, 3, 5, 6],
		"arena_mechanics": ["toxin_cloud", "strobe_blackout", "scalpel_homing", "isolation_pulse", "sedative_mist"],
	},
	"boss_5": {
		"personality": "Núcleo industrial de asedio del Distrito Carmesí",
		"combat_style": "Fuego de supresión láser rotatorio, misiles rastreadores y sobrecarga térmica",
		"movement_style": "thruster_hover",
		"preferred_distance": "long",
		"vulnerability": "shock",
		"max_phases": 3,
		"families": ["crimson_laser", "seeker_missiles", "thermal_overdrive", "gatling_sweep", "plasma_mortar", "ion_shield", "furnace_ring", "core_meltdown"],
		"trajectories": ["straight", "diagonal", "limited_homing", "parabolic_arc", "radial_ring", "spiral", "wall_ricochet", "compound_split"],
		"patterns": ["single", "laser_cross", "salvo_chain", "mortar_barrage", "overdrive_cycle", "suppressive_arc", "missile_rain", "core_burst"],
		"elements": ["fire_burn", "explosive_blast", "arc_energy", "shock_stun", "shockwave_push", "dark_siphon"],
		"spreads": [2, 3, 4, 6, 9],
		"arena_mechanics": ["laser_sweep", "heat_vent", "missile_lock", "reactor_pulse", "slag_drop"],
	},
	"boss_6": {
		"personality": "Bestia espectral del Bosque Sepultado alimentada por el duelo",
		"combat_style": "Zarpazos espectrales con robo vital, desapariciones y lluvia maldita",
		"movement_style": "spectral_glide",
		"preferred_distance": "close",
		"vulnerability": "burn",
		"max_phases": 3,
		"families": ["tomb_claw", "wraith_howl", "crypt_scythe", "mist_vanish", "grave_eruption", "soul_siphon", "spectral_flock", "nightmare_cleave"],
		"trajectories": ["curved_bezier", "spiral", "limited_homing", "sinusoidal_wave", "radial_ring", "diagonal", "compound_split", "straight"],
		"patterns": ["single", "vanish_claw", "soul_drain_seq", "double_scythe", "howl_cascade", "flock_strafe", "grave_ambush", "eclipse_shriek"],
		"elements": ["dark_siphon", "shadow_veil", "supernatural_curse", "venom_toxin", "ice_chill", "shockwave_push"],
		"spreads": [1, 3, 5, 6, 8],
		"arena_mechanics": ["grave_mist", "soul_orb", "bone_barrier", "fear_pulse", "shadow_step"],
	},
	"boss_7": {
		"personality": "Inquisidor fanático de la Catedral de los Juramentos",
		"combat_style": "Cadenas consagradas, pilares de escudo y sentencias geométricas cruzadas",
		"movement_style": "solemn_advance",
		"preferred_distance": "mid",
		"vulnerability": "armor_break",
		"max_phases": 4,
		"families": ["sacred_chains", "oath_sentence", "radiant_cross", "halberd_arc", "sanctuary_pillar", "penance_cage", "zeal_charge", "cathedral_judgment"],
		"trajectories": ["straight", "diagonal", "radial_ring", "wall_ricochet", "parabolic_arc", "curved_bezier", "compound_split", "spiral"],
		"patterns": ["single", "cross_verdict", "chain_and_cleave", "triple_edict", "pillar_formation", "inquisitor_combo", "cage_seal", "final_penance"],
		"elements": ["arc_energy", "shock_stun", "fire_burn", "shockwave_push", "explosive_blast", "supernatural_curse"],
		"spreads": [2, 4, 5, 6, 8],
		"arena_mechanics": ["sacred_pillar", "radiant_floor", "chain_tether", "stained_glass_rain", "sanctified_ward"],
	},
	"boss_8": {
		"personality": "Soberano gélido que congela el tiempo en la Fortaleza Helada",
		"combat_style": "Lanzas perforantes de hielo, ráfagas de ventisca y suelo cristalizado",
		"movement_style": "glacial_skate",
		"preferred_distance": "long",
		"vulnerability": "burn",
		"max_phases": 3,
		"families": ["glacial_lance", "blizzard_gale", "permafrost_ring", "icicle_barrage", "zero_armor", "frost_mirror", "avalanche_surge", "absolute_zero"],
		"trajectories": ["straight", "diagonal", "sinusoidal_wave", "radial_ring", "wall_ricochet", "curved_bezier", "spiral", "compound_split"],
		"patterns": ["single", "ice_volley", "blizzard_push", "shatter_ricochet", "skate_and_lance", "crystal_sequence", "avalanche_combo", "zero_nova"],
		"elements": ["ice_chill", "shockwave_push", "arc_energy", "shadow_veil", "supernatural_curse", "explosive_blast"],
		"spreads": [2, 3, 5, 7, 10],
		"arena_mechanics": ["ice_slick", "blizzard_wind", "falling_icicle", "frost_nova", "crystal_prism"],
	},
	"boss_9": {
		"personality": "Comandante táctico del Reino de los Ausentes",
		"combat_style": "Tajos marciales combinados con ecos militares y bombardeo coordinado",
		"movement_style": "commander_stride",
		"preferred_distance": "variable",
		"vulnerability": "shock",
		"max_phases": 4,
		"families": ["cross_slash", "fallen_volley", "artillery_rain", "echo_charge", "tactical_feint", "shield_breaker", "banner_rally", "warlord_execution"],
		"trajectories": ["straight", "parabolic_arc", "diagonal", "curved_bezier", "compound_split", "limited_homing", "radial_ring", "wall_ricochet"],
		"patterns": ["single", "tactical_two_step", "feint_into_barrage", "pincer_echo", "execution_chain", "siege_rain", "banner_formation", "warlord_blitz"],
		"elements": ["explosive_blast", "fire_burn", "shockwave_push", "shock_stun", "dark_siphon", "arc_energy"],
		"spreads": [1, 3, 4, 6, 8],
		"arena_mechanics": ["mortar_zone", "echo_clone", "shrapnel_wave", "banner_buff", "breach_charge"],
	},
	"boss_10": {
		"personality": "Vane, El Señor del Bucle — arquitecto frío del ciclo temporal",
		"combat_style": "Hechicería cronomántica en 4 Fases con grietas, rebotes y colapso gravitatorio",
		"movement_style": "chronos_warp",
		"preferred_distance": "variable",
		"vulnerability": "combo",
		"max_phases": 4,
		"families": ["chrono_blade", "reality_rift", "time_rewind_orb", "eclipse_spiral", "loop_paradox", "gravity_collapse", "dimensional_dash", "temporal_singularity"],
		"trajectories": ["spiral", "limited_homing", "curved_bezier", "radial_ring", "compound_split", "wall_ricochet", "sinusoidal_wave", "diagonal"],
		"patterns": ["single", "chrono_double", "rift_sequence", "paradox_cross", "warp_backstab", "singularity_chain", "eclipse_symphony", "final_collapse"],
		"elements": ["supernatural_curse", "dark_siphon", "arc_energy", "shadow_veil", "explosive_blast", "shock_stun"],
		"spreads": [2, 4, 6, 8, 12],
		"arena_mechanics": ["time_dilation", "spatial_rift", "eclipse_beam", "gravity_well", "loop_echo"],
	},
	"secret_boss_1": {
		"personality": "El Custodio de Cintas — archivo viviente de grabaciones prohibidas",
		"combat_style": "Ondas sónicas rítmicas y borrado de área",
		"movement_style": "hover_oscillate",
		"preferred_distance": "long",
		"vulnerability": "shock",
		"max_phases": 3,
		"families": ["sonic_wave", "tape_lash", "memory_wipe", "static_ring", "resonance_beam", "echo_split", "reel_snare", "archive_overload"],
		"trajectories": ["sinusoidal_wave", "spiral", "radial_ring", "wall_ricochet", "straight", "curved_bezier", "compound_split", "limited_homing"],
		"patterns": ["single", "harmonic_double", "freq_sweep", "static_cascade", "resonance_chain", "feedback_loop", "reel_burst", "tape_finale"],
		"elements": ["arc_energy", "shock_stun", "supernatural_curse", "shadow_veil", "shockwave_push", "dark_siphon"],
		"spreads": [2, 3, 5, 7, 9],
		"arena_mechanics": ["sonic_pulse", "static_zone", "magnetic_pull", "echo_bar", "reel_cut"],
	},
	"secret_boss_2": {
		"personality": "El Especimen Cero — mutación biológica desatada del sanatorio",
		"combat_style": "Frenesí agresivo cuerpo a cuerpo con regeneración y toxinas",
		"movement_style": "feral_leap",
		"preferred_distance": "close",
		"vulnerability": "burn",
		"max_phases": 3,
		"families": ["mutant_claw", "acid_spit", "bio_surge", "leap_maul", "tendril_whip", "blood_frenzy", "spore_burst", "apex_devour"],
		"trajectories": ["parabolic_arc", "diagonal", "curved_bezier", "compound_split", "radial_ring", "straight", "sinusoidal_wave", "limited_homing"],
		"patterns": ["single", "feral_combo", "spit_and_pounce", "acid_rain", "frenzy_chain", "tendril_lock", "bio_burst", "apex_rampage"],
		"elements": ["venom_toxin", "dark_siphon", "explosive_blast", "shockwave_push", "fire_burn", "supernatural_curse"],
		"spreads": [1, 3, 4, 6, 8],
		"arena_mechanics": ["acid_pool", "bio_spore", "wall_leap", "rage_roar", "cell_breach"],
	},
	"secret_boss_3": {
		"personality": "El Conductor Espectral del Tren Sin Destino",
		"combat_style": "Embestidas ferroviarias implacables y calderas de vapor ardiente",
		"movement_style": "locomotive_charge",
		"preferred_distance": "variable",
		"vulnerability": "chill",
		"max_phases": 3,
		"families": ["steam_blast", "phantom_charge", "rail_spike", "furnace_wave", "whistle_shock", "coal_bomb", "carriage_sweep", "midnight_express"],
		"trajectories": ["straight", "wall_ricochet", "parabolic_arc", "diagonal", "sinusoidal_wave", "radial_ring", "compound_split", "curved_bezier"],
		"patterns": ["single", "boiler_double", "express_pass", "brake_quake", "steam_curtain", "track_barrage", "whistle_stagger", "end_of_line"],
		"elements": ["fire_burn", "explosive_blast", "shockwave_push", "arc_energy", "shadow_veil", "shock_stun"],
		"spreads": [2, 3, 5, 6, 9],
		"arena_mechanics": ["steam_vent", "speed_rails", "spark_trail", "piston_slam", "pressure_wave"],
	},
	"secret_boss_4": {
		"personality": "La Sombra del Pasado — reflejo espejo del propio protagonista",
		"combat_style": "Esgrima rápida, réplicas marciales y contraataques ilusorios",
		"movement_style": "mirror_duelist",
		"preferred_distance": "close",
		"vulnerability": "heavy",
		"max_phases": 4,
		"families": ["mirror_combo", "eclipse_counter", "shadow_dash", "afterimage_volley", "blade_tempest", "memory_break", "duel_lunge", "true_reflection"],
		"trajectories": ["straight", "curved_bezier", "diagonal", "limited_homing", "compound_split", "spiral", "sinusoidal_wave", "radial_ring"],
		"patterns": ["single", "three_hit_duel", "counter_bait", "mirror_flank", "tempest_chain", "dash_cross", "afterimage_seq", "mirror_finale"],
		"elements": ["shadow_veil", "dark_siphon", "supernatural_curse", "arc_energy", "shock_stun", "fire_burn"],
		"spreads": [1, 2, 3, 5, 7],
		"arena_mechanics": ["mirror_decoy", "counter_stance", "eclipse_arc", "memory_flash", "duel_ring"],
	},
	"secret_boss_5": {
		"personality": "El Hacedor del Bucle, Forma Real Cósmica",
		"combat_style": "Apoteosis cósmica de 4 Fases combinando relojería temporal y agujeros negros",
		"movement_style": "cosmic_omnipresence",
		"preferred_distance": "variable",
		"vulnerability": "all",
		"max_phases": 4,
		"families": ["cosmos_fracture", "void_horizon", "astral_spears", "eclipse_judgment", "loop_convergence", "stellar_collapse", "timeless_blink", "omega_unmaking"],
		"trajectories": ["spiral", "radial_ring", "limited_homing", "compound_split", "curved_bezier", "sinusoidal_wave", "wall_ricochet", "diagonal"],
		"patterns": ["single", "astral_cross", "horizon_pull", "eclipse_sequence", "void_constellation", "convergence_chain", "cosmic_storm", "omega_finale"],
		"elements": ["supernatural_curse", "dark_siphon", "explosive_blast", "arc_energy", "ice_chill", "fire_burn"],
		"spreads": [3, 5, 7, 9, 12],
		"arena_mechanics": ["singularity_pull", "starfall_rain", "eclipse_laser", "void_fissure", "chrono_freeze"],
	},
}


class AdaptationTracker extends RefCounted:
	var close_events: float = 0.0
	var ranged_events: float = 0.0
	var left_bias_events: float = 0.0
	var right_bias_events: float = 0.0
	var air_events: float = 0.0

	func observe(player: Node2D, boss_pos: Vector2, delta: float) -> void:
		if player == null:
			return
		var dist := boss_pos.distance_to(player.global_position)
		if dist <= 165.0:
			close_events += delta
		elif dist >= 340.0:
			ranged_events += delta
		if player.global_position.x < boss_pos.x - 24.0:
			left_bias_events += delta
		elif player.global_position.x > boss_pos.x + 24.0:
			right_bias_events += delta
		if "velocity" in player and absf(player.velocity.y) > 85.0:
			air_events += delta
		var decay := maxf(0.0, 1.0 - delta * 0.08)
		close_events *= decay
		ranged_events *= decay
		left_bias_events *= decay
		right_bias_events *= decay
		air_events *= decay

	func get_adaptation_tag() -> String:
		if close_events > ranged_events + 1.8:
			return "ANTI_CLOSE"
		if ranged_events > close_events + 2.2:
			return "ANTI_RANGED"
		if air_events > 1.8:
			return "ANTI_AIR"
		if left_bias_events > right_bias_events + 2.0:
			return "COVER_LEFT"
		if right_bias_events > left_bias_events + 2.0:
			return "COVER_RIGHT"
		return "BALANCED"


static func get_profile(boss_id: String) -> Dictionary:
	return BOSS_PROFILES.get(boss_id, BOSS_PROFILES["boss_1"])


static func get_boss_executor(fam: String) -> String:
	return str(BOSS_FAMILY_EXECUTOR_MAP.get(fam, "boss_barrage"))


static func compute_boss_combination_capacity(boss_id: String) -> int:
	var prof := get_profile(boss_id)
	var fam: int = (prof["families"] as Array).size()
	var traj: int = (prof["trajectories"] as Array).size()
	var spd := ProceduralAttackEngine.SPEED_TIERS.size()
	var tm := ProceduralAttackEngine.TIMING_TIERS.size()
	var pat: int = (prof["patterns"] as Array).size()
	var elm: int = (prof["elements"] as Array).size()
	var spr: int = (prof["spreads"] as Array).size()
	var aim := ProceduralAttackEngine.AIM_MODES.size()
	var ar: int = (prof["arena_mechanics"] as Array).size()
	return fam * traj * spd * tm * pat * elm * spr * aim * ar


static func _build_boss_spec(
	boss_id: String, phase: int, fam: String, traj: String, s_idx: int, tm_idx: int,
	pat: String, elm: String, spr: int, aim: String, arena_m: String
) -> ProceduralAttackEngine.AttackSpec:
	var spec := ProceduralAttackEngine.AttackSpec.new()
	spec.archetype = boss_id
	spec.family = fam
	spec.executor_kind = get_boss_executor(fam)
	spec.category = "SPECIAL" if spec.executor_kind in ["boss_combo", "boss_vortex", "boss_summon", "boss_ring"] else ("PHYSICAL" if spec.executor_kind in ["boss_slam", "boss_charge"] else "RANGED")
	spec.trajectory = traj
	spec.speed_idx = clampi(s_idx, 0, ProceduralAttackEngine.SPEED_TIERS.size() - 1)
	spec.timing_idx = clampi(tm_idx, 0, ProceduralAttackEngine.TIMING_TIERS.size() - 1)
	spec.speed_mult = float(ProceduralAttackEngine.SPEED_TIERS[spec.speed_idx]) * (1.0 + float(phase - 1) * 0.09)
	var tm: Dictionary = ProceduralAttackEngine.TIMING_TIERS[spec.timing_idx]
	spec.telegraph = maxf(0.30, float(tm["telegraph"]) - float(phase - 1) * 0.03)
	spec.recovery = maxf(0.24, float(tm["recovery"]) - float(phase - 1) * 0.02)
	spec.step_interval = float(tm["interval"])
	spec.pattern = pat
	spec.hit_count = 3 if (spec.executor_kind == "boss_combo" or "cascade" in pat or "chain" in pat or "flurry" in pat or "combo" in pat or "triple" in pat or "symphony" in pat) else (2 if ("double" in pat or "cross" in pat or "two" in pat or "seq" in pat) else 1)
	spec.element = elm
	var em: Dictionary = ProceduralAttackEngine.ELEMENT_META.get(elm, ProceduralAttackEngine.ELEMENT_META["arc_energy"])
	spec.status_effect = str(em["status"])
	spec.tint = em["color"]
	spec.spread_count = spr
	spec.aim_mode = aim
	spec.followup = arena_m
	spec.bounces = 2 if traj == "wall_ricochet" else 0
	spec.homing = 2.8 if traj == "limited_homing" else 0.0
	spec.is_dash = spec.executor_kind == "boss_charge" or ("charge" in fam or "pounce" in fam or "dash" in fam or "surge" in fam or "lunge" in fam)
	spec.is_melee = spec.executor_kind == "boss_slam"
	spec.spawns_hazard = (phase >= 2) or spec.executor_kind == "boss_zone"
	spec.phase = phase
	spec.range_px = 190.0 if spec.is_melee else 680.0
	spec.damage_mult = 1.0 + float(phase - 1) * 0.14
	spec.semantic_signature = "%s|%s|%s|%s|%d|%d|%s|%s|%d|%s|%s" % [
		boss_id, fam, spec.executor_kind, traj, spec.speed_idx, spec.timing_idx, pat, elm, spr, aim, arena_m
	]
	spec.hash_id = ProceduralAttackEngine._hash_spec([spec.semantic_signature])
	return spec


static func build_boss_spec_by_linear_index(boss_id: String, linear_idx: int, phase: int = 2) -> ProceduralAttackEngine.AttackSpec:
	var prof := get_profile(boss_id)
	var fams: Array = prof["families"]
	var trajs: Array = prof["trajectories"]
	var pats: Array = prof["patterns"]
	var elms: Array = prof["elements"]
	var sprs: Array = prof["spreads"]
	var arenas: Array = prof["arena_mechanics"]
	var rem := absi(linear_idx)
	var fam_i := rem % fams.size()
	rem /= fams.size()
	var traj_i := rem % trajs.size()
	rem /= trajs.size()
	var pat_i := rem % pats.size()
	rem /= pats.size()
	var elm_i := rem % elms.size()
	rem /= elms.size()
	var ar_i := rem % arenas.size()
	rem /= arenas.size()
	var spd_i := rem % ProceduralAttackEngine.SPEED_TIERS.size()
	rem /= ProceduralAttackEngine.SPEED_TIERS.size()
	var tm_i := rem % ProceduralAttackEngine.TIMING_TIERS.size()
	rem /= ProceduralAttackEngine.TIMING_TIERS.size()
	var spr_i := rem % sprs.size()
	rem /= sprs.size()
	var aim_i := rem % ProceduralAttackEngine.AIM_MODES.size()
	return _build_boss_spec(
		boss_id, phase, str(fams[fam_i]), str(trajs[traj_i]), spd_i, tm_i,
		str(pats[pat_i]), str(elms[elm_i]), int(sprs[spr_i]),
		str(ProceduralAttackEngine.AIM_MODES[aim_i]), str(arenas[ar_i])
	)


static func run_boss_batch_audit(boss_id: String, batch_size: int = 12000, batches: int = 5) -> Dictionary:
	var cap := compute_boss_combination_capacity(boss_id)
	var valid_count := 0
	var seen_sigs: Dictionary = {}
	var fam_counts: Dictionary = {}
	var step := maxi(1, cap / maxi(1, batch_size * batches))
	if step % 2 == 0:
		step += 1
	while (step % 3 == 0) or (step % 5 == 0) or (step % 7 == 0):
		step += 2
	var sampled := 0
	for b in range(batches):
		var offset := b * 19
		for i in range(batch_size):
			var idx := (offset + i * step + b * step) % cap
			var spec := build_boss_spec_by_linear_index(boss_id, idx, 2)
			sampled += 1
			if ProceduralAttackEngine.validate_attack(spec, false, Vector2.ZERO, null):
				if not seen_sigs.has(spec.semantic_signature):
					seen_sigs[spec.semantic_signature] = true
					valid_count += 1
					fam_counts[spec.family] = int(fam_counts.get(spec.family, 0)) + 1
	return {
		"boss_id": boss_id,
		"theoretical_capacity": cap,
		"sampled": sampled,
		"unique_valid": valid_count,
		"duplicate_rate": 1.0 - (float(valid_count) / float(maxi(1, sampled))),
		"families_covered": fam_counts.size(),
	}


static func generate_boss_attack(boss_id: String, phase: int, dist_to_player: float, tracker: AdaptationTracker, rng: RandomNumberGenerator, recent_hashes: Array[int], space: PhysicsDirectSpaceState2D, boss_pos: Vector2) -> ProceduralAttackEngine.AttackSpec:
	var prof := get_profile(boss_id)
	var fams: Array = prof["families"]
	var trajs: Array = prof["trajectories"]
	var pats: Array = prof["patterns"]
	var elms: Array = prof["elements"]
	var sprs: Array = prof["spreads"]
	var arenas: Array = prof["arena_mechanics"]
	var max_ph := int(prof.get("max_phases", 3))

	# Phase-gated move pool: Phase 1 learns fundamentals (0..3), Phase 2 adds tactical (0..5),
	# Phase 3 unlocks heavy & arena combos (0..6/7), Final Phase unlocks signature climax (7)
	var max_fam_idx := mini(fams.size() - 1, 3 if phase == 1 else (5 if phase == 2 else (fams.size() - 1 if phase >= max_ph else fams.size() - 2)))
	var adapt := tracker.get_adaptation_tag() if tracker != null else "BALANCED"

	for attempt in range(14):
		var fam_idx := rng.randi_range(0, max_fam_idx)
		if attempt < 4:
			if phase >= 2 and rng.randf() < 0.45:
				fam_idx = rng.randi_range(maxi(0, max_fam_idx - 2), max_fam_idx)
			elif adapt == "ANTI_CLOSE" and dist_to_player < 180.0:
				fam_idx = mini(max_fam_idx, maxi(0, max_fam_idx - (attempt % 2)))
			elif adapt == "ANTI_RANGED" and dist_to_player > 320.0:
				fam_idx = rng.randi_range(0, mini(3, max_fam_idx))

		var fam := str(fams[fam_idx])
		var traj := str(trajs[rng.randi_range(0, trajs.size() - 1)])
		var s_idx := rng.randi_range(0, ProceduralAttackEngine.SPEED_TIERS.size() - 1)
		var tm_idx := rng.randi_range(0, ProceduralAttackEngine.TIMING_TIERS.size() - 1)
		var pat := str(pats[rng.randi_range(0, pats.size() - 1)])
		var elm := str(elms[rng.randi_range(0, elms.size() - 1)])
		var spr := int(sprs[mini(sprs.size() - 1, maxi(0, phase - 1 + rng.randi_range(0, 2)))])
		var aim_idx := rng.randi_range(0, ProceduralAttackEngine.AIM_MODES.size() - 1)
		if adapt == "ANTI_AIR":
			aim_idx = 2
		elif adapt == "ANTI_RANGED":
			aim_idx = 1
		var aim := str(ProceduralAttackEngine.AIM_MODES[aim_idx])
		var arena_m := str(arenas[rng.randi_range(0, arenas.size() - 1)])

		var spec := _build_boss_spec(boss_id, phase, fam, traj, s_idx, tm_idx, pat, elm, spr, aim, arena_m)
		if spec.hash_id in recent_hashes and attempt < 11:
			continue
		if ProceduralAttackEngine.validate_attack(spec, false, boss_pos, space):
			recent_hashes.append(spec.hash_id)
			if recent_hashes.size() > 18:
				recent_hashes.pop_front()
			return spec

	return _build_boss_spec(boss_id, phase, str(fams[0]), "straight", 2, 1, "single", str(elms[0]), mini(3, phase + 1), "direct", str(arenas[0]))
