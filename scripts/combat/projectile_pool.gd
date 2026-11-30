class_name ProjectilePool
extends RefCounted

## Reusable object pool for combat projectiles preventing unbounded node allocation
## and memory churn during intense multi-pattern enemy and boss encounters.

const MAX_ACTIVE_PROJECTILES := 140
const PREWARM_COUNT := 24

var _scene_proj: PackedScene = null
var _layer: Node2D = null
var _inactive: Array = []
var _active: Array = []
var total_spawned_count: int = 0
var peak_active_count: int = 0
var reused_count: int = 0


func _get_proj_scene() -> PackedScene:
	if _scene_proj == null:
		_scene_proj = ResourceLoader.load("res://scenes/game/projectiles/projectile.tscn") as PackedScene
	return _scene_proj


func _init(projectiles_layer: Node2D = null) -> void:
	_layer = projectiles_layer
	if _layer != null:
		prewarm(PREWARM_COUNT)


func prewarm(count: int) -> void:
	if _layer == null or not is_instance_valid(_layer):
		return
	var sc := _get_proj_scene()
	if sc == null:
		return
	for i in range(count):
		if _inactive.size() + _active.size() >= MAX_ACTIVE_PROJECTILES:
			break
		var p := sc.instantiate() as Area2D
		if p == null:
			continue
		p.visible = false
		p.set_physics_process(false)
		p.monitoring = false
		p.monitorable = false
		if "pool_owner" in p:
			p.pool_owner = self
		_layer.add_child(p)
		_inactive.append(p)


func acquire() -> Area2D:
	if _layer == null or not is_instance_valid(_layer):
		return null
	if _active.size() >= MAX_ACTIVE_PROJECTILES:
		while not _active.is_empty():
			var raw_old: Variant = _active.pop_front()
			if is_instance_valid(raw_old) and raw_old is Area2D:
				var oldest := raw_old as Area2D
				if oldest.has_method("reset_for_pool"):
					oldest.reset_for_pool()
				oldest.visible = false
				oldest.set_physics_process(false)
				oldest.set_deferred("monitoring", false)
				oldest.set_deferred("monitorable", false)
				if not (oldest in _inactive):
					_inactive.append(oldest)
				break

	var p: Area2D = null
	while not _inactive.is_empty():
		var raw_cand: Variant = _inactive.pop_back()
		if is_instance_valid(raw_cand) and raw_cand is Area2D:
			p = raw_cand as Area2D
			reused_count += 1
			break
	if p == null:
		var sc := _get_proj_scene()
		if sc != null:
			p = sc.instantiate() as Area2D
		if p != null and _layer != null and is_instance_valid(_layer):
			_layer.add_child(p)
	if p == null:
		return null
	total_spawned_count += 1
	p.visible = true
	p.set_physics_process(true)
	p.set_deferred("monitoring", true)
	p.set_deferred("monitorable", true)
	if "pool_owner" in p:
		p.pool_owner = self
	_active.append(p)
	peak_active_count = maxi(peak_active_count, _active.size())
	return p


func recycle(proj: Area2D) -> void:
	if proj == null or not is_instance_valid(proj):
		return
	var idx := _active.find(proj)
	if idx >= 0:
		_active.remove_at(idx)
	proj.visible = false
	proj.set_physics_process(false)
	proj.set_deferred("monitoring", false)
	proj.set_deferred("monitorable", false)
	if not (proj in _inactive):
		_inactive.append(proj)


func get_active_count() -> int:
	return _active.size()


func get_pool_metrics() -> Dictionary:
	return {
		"active": _active.size(),
		"inactive": _inactive.size(),
		"total_spawned": total_spawned_count,
		"reused": reused_count,
		"peak_active": peak_active_count,
	}
