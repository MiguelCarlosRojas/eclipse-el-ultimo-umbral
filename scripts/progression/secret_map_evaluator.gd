class_name SecretMapEvaluator
extends RefCounted

## Evaluates hidden discovery conditions for the 5 Secret Worlds in ECLIPSE: El Último Umbral.
## Secret worlds stay strictly invisible in all menus until genuinely earned in the active campaign.


static func evaluate_new_secrets(prog_mgr: Node, narr_mgr: Node) -> Array[String]:
	var newly: Array[String] = []
	if prog_mgr == null or narr_mgr == null:
		return newly

	# 1. secret_1: Hospital notes (>= 2 discovered in San Vesper) + hidden terminal activated
	var hospital_notes := 0
	for nid in ["note_4", "note_4b", "note_4c"]:
		if narr_mgr.is_note_discovered(nid):
			hospital_notes += 1
	if not prog_mgr.is_map_unlocked("secret_1") and hospital_notes >= 2 and bool(prog_mgr.hospital_terminal_activated):
		newly.append("secret_1")

	# 2. secret_2: Rusty key from Mines + morgue access in Hospital
	if not prog_mgr.is_map_unlocked("secret_2") and prog_mgr.has_item("key_rusty_mine") and bool(prog_mgr.morgue_door_opened):
		newly.append("secret_2")

	# 3. secret_3: Time-trial challenge in Distrito Carmesi
	if not prog_mgr.is_map_unlocked("secret_3") and bool(prog_mgr.crimson_trial_cleared):
		newly.append("secret_3")

	# 4. secret_4: All 4 allies alive + 3 mother lockets
	var has_lockets: bool = prog_mgr.has_item("relic_locket_1") and prog_mgr.has_item("relic_locket_2") and prog_mgr.has_item("relic_locket_3")
	if not prog_mgr.is_map_unlocked("secret_4") and narr_mgr.are_all_allies_alive() and has_lockets:
		newly.append("secret_4")

	# 5. secret_5: Defeat secret_boss_1..4 + Relic Loop Breaker
	var prev_secret_bosses := true
	for i in range(1, 5):
		if not bool(prog_mgr.defeated_bosses.get("secret_boss_%d" % i, false)):
			prev_secret_bosses = false
			break
	if not prog_mgr.is_map_unlocked("secret_5") and prev_secret_bosses and prog_mgr.has_item("relic_loop_breaker"):
		newly.append("secret_5")

	return newly
