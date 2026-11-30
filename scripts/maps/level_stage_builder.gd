class_name LevelStageBuilder
extends RefCounted

## Builds biome TileSets, physical obstacles/gates/hazards, and atmospheric
## foreground scenery/lighting for LevelArena without bloating core simulation logic.

const LevelObstaclesScript := preload("res://scripts/maps/level_obstacles.gd")


static func build_tileset(map_data: DataModels.MapData, tile_size: int) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(tile_size, tile_size)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	var ts_path := map_data.tileset if (map_data != null and not map_data.tileset.is_empty() and ResourceLoader.exists(map_data.tileset)) else "res://assets/images/maps/tileset_world.png"
	source.texture = load(ts_path)
	source.texture_region_size = Vector2i(tile_size, tile_size)
	ts.add_source(source, 0)

	for col in range(5):
		var coords := Vector2i(col, 0)
		source.create_tile(coords)
		var td := source.get_tile_data(coords, 0)
		if col in [0, 1]:
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-32, -32), Vector2(32, -32), Vector2(32, 32), Vector2(-32, 32)
			]))
		elif col == 2:
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-32, -32), Vector2(32, -32), Vector2(32, -14), Vector2(-32, -14)
			]))
			td.set_collision_polygon_one_way(0, 0, true)
	return ts


static func get_biome_accent(biome: String) -> Color:
	match biome:
		"forest": return Color(0.28, 0.62, 0.36)
		"tides": return Color(0.24, 0.56, 0.72)
		"mines": return Color(0.58, 0.44, 0.28)
		"hospital", "sanatorium": return Color(0.52, 0.66, 0.62)
		"crimson", "citadel": return Color(0.78, 0.26, 0.34)
		"graveyard", "cathedral": return Color(0.46, 0.48, 0.62)
		"ice": return Color(0.55, 0.82, 0.96)
		"cosmic": return Color(0.64, 0.38, 0.88)
		"garden": return Color(0.72, 0.46, 0.62)
		"train": return Color(0.68, 0.50, 0.34)
		_: return Color(0.52, 0.56, 0.64)


static func spawn_obstacles(
	entities_layer: Node2D,
	stage_geo: Dictionary,
	reachable_tiles: Dictionary,
	stage_width_tiles: int,
	tile_size: int,
	biome_str: String,
	dmg: int,
	on_switch: Callable,
	on_trap: Callable
) -> void:
	var markers: Array = stage_geo.get("obstacles", [])
	if markers.is_empty():
		return
	var solid: Dictionary = stage_geo.get("solid", {})
	var accent := get_biome_accent(biome_str)

	for i in range(markers.size()):
		var m: Dictionary = markers[i]
		var mtype := str(m.get("type", ""))
		var tx := int(m.get("tx", 20))
		var ty := int(m.get("ty", 9))
		var has_floor_below := solid.has(Vector2i(tx, ty + 1))
		var surf_y := (float(ty) * float(tile_size) + 20.0) if has_floor_below else (float(ty + 1) * float(tile_size) + 11.0)

		match mtype:
			"moving_h", "moving_v":
				var dx := float(m.get("dx", 4)) * float(tile_size)
				var dy := float(m.get("dy", 0)) * float(tile_size)
				var mp = LevelObstaclesScript.MovingPlatform.new()
				mp.setup(Vector2((float(tx) + 0.5) * float(tile_size), surf_y), Vector2(dx, dy), 1.05 + float(i % 4) * 0.08, Vector2(156.0, 22.0), accent.lightened(0.15), float(i) * 0.9)
				entities_layer.add_child(mp)
			"fragile":
				var fp = LevelObstaclesScript.FragilePlatform.new()
				fp.setup(Vector2((float(tx) + 1.0) * float(tile_size), float(ty + 1) * float(tile_size) + 10.0), Vector2(128.0, 20.0), accent.lightened(0.28))
				entities_layer.add_child(fp)
			"switch_gate":
				var gx := int(m.get("gx", tx + 16))
				var gy := int(m.get("gy", 8))
				var gate = LevelObstaclesScript.LockedGate.new()
				gate.setup("gate_%d" % i, Vector2((float(gx) + 0.5) * float(tile_size), float(gy) * float(tile_size)), Vector2(36.0, 188.0), accent.lightened(0.2))
				entities_layer.add_child(gate)
				var sw_pos := LevelNavigationValidator.find_nearest_reachable_world_pos(reachable_tiles, Vector2((float(tx) + 0.5) * float(tile_size), float(ty) * float(tile_size) + 16.0), stage_width_tiles)
				var sw = LevelObstaclesScript.MechanismSwitch.new()
				sw.setup("sw_%d" % i, sw_pos, Color(0.96, 0.76, 0.28), gate)
				sw.activated.connect(on_switch)
				entities_layer.add_child(sw)
			"trap_spikes", "trap_laser", "trap_poison", "trap_geyser", "trap_debris":
				var tkind := "spikes"
				var tcol := Color(0.95, 0.25, 0.35)
				if mtype == "trap_laser":
					tkind = "laser_pulse"
				elif mtype == "trap_poison":
					tkind = "poison_vent"
					tcol = Color(0.45, 0.88, 0.32)
				elif mtype == "trap_geyser":
					tkind = "frost_geyser"
					tcol = Color(0.42, 0.86, 1.0)
				elif mtype == "trap_debris":
					tkind = "falling_debris"
					tcol = Color(0.75, 0.58, 0.40)
				var trap = LevelObstaclesScript.BiomeTrapHazard.new()
				var tpos := LevelNavigationValidator.find_nearest_reachable_world_pos(reachable_tiles, Vector2((float(tx) + 0.5) * float(tile_size), float(ty) * float(tile_size) + 28.0), stage_width_tiles)
				trap.setup(tkind, tpos + Vector2(0.0, 12.0), Vector2(64.0, 28.0), tcol, dmg, float(i) * 0.7)
				trap.trap_triggered.connect(on_trap)
				entities_layer.add_child(trap)


static func populate_biome_scenery(
	owner_node: Node,
	props_layer: Node2D,
	map_data: DataModels.MapData,
	reachable_tiles: Dictionary,
	stage_width_tiles: int,
	tile_size: int,
	rng: RandomNumberGenerator
) -> void:
	if map_data == null:
		return
	var b := map_data.biome
	var prop_map := {
		"mines": "res://assets/icons/rpg_props/crystal_01.png",
		"ice": "res://assets/icons/rpg_props/crystal_01.png",
		"cosmic": "res://assets/icons/rpg_props/magic_dust_01.png",
		"crimson": "res://assets/icons/rpg_props/cauldron_01.png",
		"hospital": "res://assets/icons/rpg_props/empty_potion_bottle.png",
		"sanatorium": "res://assets/icons/rpg_props/eyeball_01.png",
		"cathedral": "res://assets/icons/rpg_props/tome_01.png",
		"archive": "res://assets/icons/rpg_props/book_01.png",
		"forest": "res://assets/icons/rpg_props/chest_closed_01.png",
		"graveyard": "res://assets/icons/rpg_props/roots_01.png",
		"tides": "res://assets/icons/rpg_props/crystal_01.png",
		"ruins": "res://assets/icons/rpg_props/chest_closed_01.png",
		"citadel": "res://assets/icons/rpg_props/magic_dust_01.png",
		"train": "res://assets/icons/rpg_props/book_01.png",
		"garden": "res://assets/icons/rpg_props/roots_01.png",
	}
	var width_px := float(stage_width_tiles * tile_size)
	var ppath := str(prop_map.get(b, "res://assets/icons/rpg_props/chest_closed_01.png"))
	var prop_count := maxi(3, int(width_px / 1100.0))
	if ResourceLoader.exists(ppath):
		for k in range(prop_count):
			var px := 310.0 + float(k) * 1050.0
			var ppos := LevelNavigationValidator.find_nearest_reachable_world_pos(reachable_tiles, Vector2(px, 600.0), stage_width_tiles)
			var pr := Sprite2D.new()
			pr.texture = load(ppath)
			pr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pr.position = ppos + Vector2(0, 6)
			pr.scale = Vector2(0.7, 0.7)
			pr.modulate = Color(0.85, 0.88, 0.94, 0.88)
			props_layer.add_child(pr)

	if b in ["hospital", "graveyard", "sanatorium", "archive", "citadel", "garden"]:
		var dec_cnt := maxi(4, int(width_px / 650.0))
		for i in range(dec_cnt):
			var dec := Sprite2D.new()
			dec.texture = load("res://assets/images/objects/blood_decal.png")
			dec.position = Vector2(rng.randf_range(180.0, width_px - 180.0), 626.0)
			dec.modulate.a = 0.72
			props_layer.add_child(dec)

		if bool(SaveManager.graphics_settings.get("shadows", true)):
			var light_cnt := maxi(3, int(width_px / 700.0))
			for li in range(light_cnt):
				var lx := 360.0 + float(li) * 700.0
				var light := PointLight2D.new()
				light.position = Vector2(lx, 260.0)
				light.color = Color(0.9, 0.25, 0.28) if b == "sanatorium" else Color(0.6, 0.85, 0.8)
				light.energy = 0.85
				var g := Gradient.new()
				g.colors = PackedColorArray([Color.WHITE, Color(0, 0, 0, 0)])
				var gt := GradientTexture2D.new()
				gt.gradient = g
				gt.fill = GradientTexture2D.FILL_RADIAL
				gt.fill_from = Vector2(0.5, 0.5)
				gt.fill_to = Vector2(0.5, 0.0)
				light.texture = gt
				light.texture_scale = 2.6
				props_layer.add_child(light)
				if not bool(SaveManager.graphics_settings.get("reduce_motion", false)):
					var tw := owner_node.create_tween().set_loops()
					tw.tween_property(light, "energy", 0.35, rng.randf_range(0.15, 0.45))
					tw.tween_property(light, "energy", 1.05, rng.randf_range(0.2, 0.6))
