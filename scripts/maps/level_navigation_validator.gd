class_name LevelNavigationValidator
extends RefCounted

## Level Geometry & Physics Navigation Auditor / Generator for all 15 Worlds (225 levels).
## Builds 15 biome-unique multi-sector levels (up to 240 tiles wide x 16 tiles tall = 15,360 x 1,024 px)
## with subterranean crypts/mineshafts, elevated canopies/cathedrals, moving/fragile obstacle slots,
## switch-gated shortcuts, and mathematically verified reachability from spawn to every objective.

const STAGE_WIDTH_TILES := 30 # Legacy baseline minimum
const STAGE_HEIGHT_TILES := 16 # 1,024 px vertical multi-tier playspace (surface y=10, crypts y=11..15, upper y=2..9)
const TILE_SIZE := 64

# Safe single-jump capabilities without double-jump skill (exp_3):
# Peak = 575^2 / (2 * 1180) = 140.1 px (~2.19 tiles) -> safe vertical climb <= 2 tiles
const MAX_SINGLE_JUMP_UP_TILES := 2
const MAX_SINGLE_JUMP_GAP_TILES := 3


static func generate_stage_cells(
	preset: String, has_note: bool = false, has_special_item: bool = false,
	target_width_tiles: int = STAGE_WIDTH_TILES, biome: String = "forest"
) -> Dictionary:
	var W := maxi(STAGE_WIDTH_TILES, target_width_tiles)
	var floor_cells: Array[Vector2i] = []
	var wall_cells: Array[Vector2i] = []
	var plat_cells: Array[Vector2i] = []
	var solid: Dictionary = {}
	var obstacle_markers: Array[Dictionary] = []

	# Perimeter walls
	for y in range(STAGE_HEIGHT_TILES):
		wall_cells.append(Vector2i(0, y))
		wall_cells.append(Vector2i(W - 1, y))
		solid[Vector2i(0, y)] = true
		solid[Vector2i(W - 1, y)] = true

	var add_floor := func(x0: int, x1: int, y: int) -> void:
		for fx in range(maxi(1, x0), mini(W - 1, x1)):
			var cell := Vector2i(fx, y)
			if not solid.has(cell):
				floor_cells.append(cell)
				solid[cell] = true

	var add_plat := func(x0: int, x1: int, y: int) -> void:
		for px in range(maxi(1, x0), mini(W - 1, x1)):
			var cell := Vector2i(px, y)
			if not solid.has(cell):
				plat_cells.append(cell)
				solid[cell] = true

	var add_wall := func(x: int, y0: int, y1: int) -> void:
		for wy in range(maxi(1, y0), mini(STAGE_HEIGHT_TILES - 1, y1)):
			var cell := Vector2i(x, wy)
			if not solid.has(cell):
				wall_cells.append(cell)
				solid[cell] = true

	# Base surface floor y=10 (with biome-specific pits / sunken crypts / train gaps for extended maps)
	for x in range(1, W - 1):
		var is_pit := (preset == "hazard_pit" and x in [10, 11, 18, 19])
		if W >= 60:
			if biome in ["mines", "graveyard", "hospital", "sanatorium"] and ((x >= 52 and x <= 68) or (x >= 132 and x <= 148)):
				is_pit = true # Opens downward into subterranean floor y=14!
			elif biome in ["tides", "train", "cosmic", "ruins"] and ((x >= 44 and x <= 46) or (x >= 84 and x <= 86) or (x >= 122 and x <= 124) or (x >= 164 and x <= 166)):
				is_pit = true # Chasms bridged by platforms / moving carts
			elif x in [39, 40, 74, 75, 112, 113, 154, 155, 192, 193]:
				is_pit = true
		if not is_pit:
			var c := Vector2i(x, 10)
			floor_cells.append(c)
			solid[c] = true

	# Sector I (x=1..29): preserves classic preset geometry + twin_towers archway compliance
	match preset:
		"forest_bridge":
			add_plat.call(3, 6, 9)
			add_plat.call(6, 10, 8)
			add_plat.call(9, 13, 7)
			add_plat.call(13, 18, 6)
			add_plat.call(18, 22, 7)
			add_plat.call(21, 25, 8)
			add_plat.call(24, 27, 9)
		"twin_towers":
			add_wall.call(8, 6, 9)
			add_wall.call(20, 6, 9)
			add_plat.call(2, 5, 9)
			add_plat.call(5, 8, 8)
			add_plat.call(4, 7, 7)
			add_plat.call(7, 12, 6)
			add_plat.call(12, 17, 5)
			add_plat.call(17, 22, 6)
			add_plat.call(22, 25, 7)
			add_plat.call(21, 24, 8)
			add_plat.call(24, 27, 9)
		"ascending_shaft":
			add_plat.call(4, 8, 9)
			add_plat.call(8, 12, 8)
			add_plat.call(12, 16, 7)
			add_plat.call(16, 20, 6)
			add_plat.call(20, 25, 5)
			add_plat.call(23, 26, 7)
			add_plat.call(24, 27, 9)
		"gauntlet_corridor":
			add_plat.call(3, 6, 9)
			add_plat.call(6, 10, 8)
			add_plat.call(9, 13, 7)
			add_plat.call(12, 16, 6)
			add_plat.call(15, 19, 8)
			add_plat.call(18, 22, 7)
			add_plat.call(21, 25, 6)
			add_plat.call(23, 26, 8)
			add_plat.call(24, 27, 9)
		"hazard_pit":
			add_plat.call(6, 9, 9)
			add_plat.call(9, 13, 8)
			add_plat.call(13, 17, 9)
			add_plat.call(13, 17, 7)
			add_plat.call(17, 21, 8)
			add_plat.call(21, 25, 9)
			add_plat.call(20, 24, 6)
			add_plat.call(23, 27, 7)
		"boss_arena":
			add_plat.call(2, 5, 9)
			add_plat.call(5, 9, 8)
			add_plat.call(9, 14, 7)
			add_plat.call(14, 20, 6)
			add_plat.call(20, 26, 7)
			add_plat.call(26, 31, 8)
			add_plat.call(31, mini(W - 3, 36), 9)

	if has_note:
		add_plat.call(22, 26, 7)
		add_plat.call(23, 27, 6)
	if has_special_item:
		add_plat.call(13, 17, 7)
		add_plat.call(14, 17, 6)

	# Expansive Multi-Sector World Architecture (Sectors 2 .. 12 when W >= 60)
	if W >= 60:
		# Subterranean safety/basin floor at y=15 so pits & crypts are always traversable!
		add_floor.call(1, W - 1, 15)

		match biome:
			"forest":
				# Canopy treehouses (y=4..8), root bridges, ambush clearings, hollow secret shrine
				add_plat.call(32, 37, 9)
				add_plat.call(37, 43, 8)
				add_plat.call(43, 49, 6)
				add_plat.call(49, 55, 5)
				add_plat.call(54, 61, 7)
				add_plat.call(61, 67, 8)
				add_plat.call(72, 78, 9)
				add_plat.call(78, 84, 7)
				add_plat.call(84, 92, 5)
				add_plat.call(92, 98, 7)
				obstacle_markers.append({"type": "moving_h", "tx": 44, "ty": 9, "dx": 4, "dy": 0})
				obstacle_markers.append({"type": "fragile", "tx": 74, "ty": 9})
				obstacle_markers.append({"type": "trap_poison", "tx": 64, "ty": 9})
			"tides":
				# Flooded lower canal arches + upper stone aqueducts + crumbling dock spans
				add_plat.call(34, 41, 8)
				add_plat.call(42, 48, 7)
				add_plat.call(50, 58, 9)
				add_wall.call(59, 6, 9)
				add_plat.call(57, 63, 6)
				add_plat.call(64, 71, 8)
				add_plat.call(81, 89, 8)
				add_plat.call(90, 96, 6)
				obstacle_markers.append({"type": "moving_h", "tx": 43, "ty": 9, "dx": 4, "dy": 0})
				obstacle_markers.append({"type": "fragile", "tx": 84, "ty": 9})
				obstacle_markers.append({"type": "trap_geyser", "tx": 55, "ty": 9})
			"mines", "hospital", "graveyard", "sanatorium":
				# Deep subterranean shafts & crypts (y=11..14) + stepped ladders back up + upper balconies!
				for sx0 in [50, 130]:
					if sx0 + 20 < W - 2:
						add_plat.call(sx0, sx0 + 4, 11)
						add_plat.call(sx0 + 3, sx0 + 7, 13)
						add_plat.call(sx0 + 7, sx0 + 14, 14)
						add_plat.call(sx0 + 13, sx0 + 17, 13)
						add_plat.call(sx0 + 16, sx0 + 20, 11)
				add_plat.call(33, 39, 9)
				add_plat.call(39, 45, 7)
				add_plat.call(45, 51, 6)
				add_plat.call(72, 79, 8)
				add_plat.call(82, 89, 6)
				add_plat.call(90, 96, 8)
				obstacle_markers.append({"type": "moving_v", "tx": 58, "ty": 13, "dx": 0, "dy": -5})
				obstacle_markers.append({"type": "switch_gate", "tx": 54, "ty": 14, "gx": 76, "gy": 8})
				obstacle_markers.append({"type": "trap_debris", "tx": 62, "ty": 13})
				obstacle_markers.append({"type": "trap_poison", "tx": 94, "ty": 9})
			"crimson", "citadel", "archive":
				# Vertical industrial/citadel defense tiers + laser corridors + switch-unlocked gates
				add_wall.call(46, 5, 9)
				add_plat.call(34, 40, 9)
				add_plat.call(40, 48, 7)
				add_plat.call(45, 52, 5)
				add_plat.call(52, 59, 7)
				add_plat.call(62, 69, 9)
				add_plat.call(70, 77, 7)
				add_plat.call(78, 86, 5)
				add_plat.call(87, 94, 7)
				obstacle_markers.append({"type": "moving_v", "tx": 36, "ty": 9, "dx": 0, "dy": -4})
				obstacle_markers.append({"type": "switch_gate", "tx": 49, "ty": 4, "gx": 64, "gy": 8})
				obstacle_markers.append({"type": "trap_laser", "tx": 66, "ty": 9})
				obstacle_markers.append({"type": "trap_laser", "tx": 88, "ty": 9})
			"cathedral", "ice", "garden", "cosmic":
				# Soaring vertical climbing spires (y=3..9) + fragile ice/mirage bridges + vertical lifts
				add_plat.call(32, 37, 9)
				add_plat.call(36, 41, 7)
				add_plat.call(40, 46, 5)
				add_plat.call(45, 51, 3) # Towering spire / crystal shrine perch
				add_plat.call(50, 56, 5)
				add_plat.call(55, 62, 7)
				add_plat.call(63, 70, 9)
				add_plat.call(72, 79, 8)
				add_plat.call(80, 88, 6)
				add_plat.call(89, 95, 8)
				obstacle_markers.append({"type": "fragile", "tx": 39, "ty": 9})
				obstacle_markers.append({"type": "fragile", "tx": 74, "ty": 9})
				obstacle_markers.append({"type": "moving_h", "tx": 58, "ty": 6, "dx": 5, "dy": 0})
				obstacle_markers.append({"type": "trap_geyser", "tx": 67, "ty": 9})
			_:
				# ruins / train: shattered fortress spans & moving train couplings
				add_plat.call(32, 38, 9)
				add_plat.call(40, 48, 8)
				add_plat.call(50, 58, 7)
				add_plat.call(60, 68, 9)
				add_plat.call(70, 78, 7)
				add_plat.call(80, 88, 6)
				add_plat.call(90, 96, 8)
				obstacle_markers.append({"type": "moving_h", "tx": 44, "ty": 9, "dx": 3, "dy": 0})
				obstacle_markers.append({"type": "fragile", "tx": 84, "ty": 9})
				obstacle_markers.append({"type": "trap_spikes", "tx": 63, "ty": 9})

		# Outer Sectors 6..12 (x = 98 .. W - 4): repeating themed vertical wings, puzzle gates, ambushes & sanctuary
		var cursor := 98
		var sector_idx := 6
		while cursor < W - 12:
			var span := mini(24, (W - 4) - cursor)
			if span < 10:
				break
			add_plat.call(cursor, cursor + 4, 9)
			add_plat.call(cursor + 4, cursor + 9, 7)
			if sector_idx % 2 == 0:
				add_wall.call(cursor + 11, 5, 9)
				add_plat.call(cursor + 9, cursor + 15, 5)
				add_plat.call(cursor + 14, cursor + 19, 7)
				obstacle_markers.append({"type": "switch_gate", "tx": cursor + 12, "ty": 4, "gx": cursor + 17, "gy": 8})
			else:
				add_plat.call(cursor + 8, cursor + 14, 12)
				add_plat.call(cursor + 14, cursor + 19, 8)
				obstacle_markers.append({"type": "moving_h", "tx": cursor + 6, "ty": 9, "dx": 4, "dy": 0})
			add_plat.call(cursor + 18, mini(W - 3, cursor + span), 9)
			var trap_kind := "trap_laser" if biome in ["crimson", "citadel"] else ("trap_geyser" if biome in ["ice", "tides"] else "trap_spikes")
			obstacle_markers.append({"type": trap_kind, "tx": cursor + 15, "ty": 9})
			cursor += span
			sector_idx += 1

	return {
		"floor": floor_cells,
		"walls": wall_cells,
		"platforms": plat_cells,
		"solid": solid,
		"width_tiles": W,
		"height_tiles": STAGE_HEIGHT_TILES,
		"obstacles": obstacle_markers,
	}


static func get_standable_positions(solid: Dictionary, width_tiles: int = STAGE_WIDTH_TILES) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in solid.keys():
		if cell.x <= 0 or cell.x >= width_tiles - 1 or cell.y <= 1:
			continue
		if not solid.has(Vector2i(cell.x, cell.y - 1)):
			out.append(Vector2i(cell.x, cell.y - 1))
	return out


static func compute_reachable_stand_tiles(solid: Dictionary, start_tile: Vector2i = Vector2i(2, 9), width_tiles: int = STAGE_WIDTH_TILES) -> Dictionary:
	var standable := get_standable_positions(solid, width_tiles)
	var stand_set: Dictionary = {}
	for s in standable:
		stand_set[s] = true
	if not stand_set.has(start_tile) and not standable.is_empty():
		start_tile = standable[0]

	var visited: Dictionary = {start_tile: true}
	var q: Array[Vector2i] = [start_tile]
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		for dx in range(-4, 5):
			for step_y in range(-2, 13):
				var cand := Vector2i(cur.x + dx, cur.y + step_y)
				if visited.has(cand) or not stand_set.has(cand):
					continue
				var adx := absi(dx)
				var dy := cur.y - cand.y # positive = climbing upward
				var can_reach := false
				if dy == 0 and adx <= 3:
					can_reach = _has_clear_arc(solid, cur, cand)
				elif dy > 0 and dy <= MAX_SINGLE_JUMP_UP_TILES and adx <= MAX_SINGLE_JUMP_GAP_TILES:
					can_reach = _has_clear_arc(solid, cur, cand)
				elif dy < 0 and adx <= 4:
					can_reach = _has_clear_drop(solid, cur, cand)
				if can_reach:
					visited[cand] = true
					q.append(cand)
	return visited


static func _has_clear_arc(solid: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	var step_x := 1 if b.x >= a.x else -1
	var min_y := mini(a.y, b.y) - 1
	var max_y := maxi(a.y, b.y)
	var x := a.x
	while x != b.x + step_x:
		var blocked_col := true
		for y in range(maxi(1, min_y), mini(STAGE_HEIGHT_TILES - 1, max_y + 1)):
			if not solid.has(Vector2i(x, y)):
				blocked_col = false
				break
		if blocked_col:
			return false
		x += step_x
	return true


static func _has_clear_drop(solid: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	var step_x := 1 if b.x >= a.x else -1
	var x := a.x
	while x != b.x + step_x:
		if solid.has(Vector2i(x, a.y)) and x != a.x:
			return false
		x += step_x
	return true


static func find_nearest_reachable_world_pos(reachable: Dictionary, desired_px: Vector2, width_tiles: int = STAGE_WIDTH_TILES) -> Vector2:
	var tx := clampi(int(round(desired_px.x / float(TILE_SIZE))), 2, width_tiles - 3)
	var ty := clampi(int(round(desired_px.y / float(TILE_SIZE))), 2, STAGE_HEIGHT_TILES - 2)
	var best: Vector2i = Vector2i(tx, 9)
	var best_d := 999999.0
	for tile: Vector2i in reachable.keys():
		var d := Vector2(float(tile.x - tx), float(tile.y - ty) * 1.4).length()
		if d < best_d:
			best_d = d
			best = tile
	return Vector2((float(best.x) + 0.5) * float(TILE_SIZE), float(best.y) * float(TILE_SIZE) + 28.0)


static func validate_level_navigation(lvl: DataModels.LevelData, target_width_tiles: int = STAGE_WIDTH_TILES) -> Dictionary:
	var W := maxi(STAGE_WIDTH_TILES, target_width_tiles)
	var geo := generate_stage_cells(lvl.layout_preset, not lvl.note_id.is_empty(), not lvl.special_item_id.is_empty(), W, lvl.biome)
	var solid: Dictionary = geo["solid"]
	var reachable := compute_reachable_stand_tiles(solid, Vector2i(2, 9), W)
	var portal_tile := Vector2i(W - 3, 9) if not lvl.boss_level else Vector2i(15, 9)
	var right_reachable := reachable.has(Vector2i(W - 3, 9)) or reachable.has(Vector2i(W - 2, 9)) or reachable.has(Vector2i(W - 4, 8)) or reachable.has(Vector2i(W - 4, 9))
	var standable := get_standable_positions(solid, W)
	var unreachable_platforms: Array[Vector2i] = []
	for s in standable:
		if not reachable.has(s):
			unreachable_platforms.append(s)
	return {
		"ok": reachable.has(portal_tile) and right_reachable and unreachable_platforms.is_empty(),
		"portal_reachable": reachable.has(portal_tile),
		"right_reachable": right_reachable,
		"unreachable_platforms": unreachable_platforms,
		"reachable_count": reachable.size(),
		"width_tiles": W,
	}
