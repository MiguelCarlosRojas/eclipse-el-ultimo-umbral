class_name LevelObstacles
extends RefCounted

## Interactive multi-biome obstacles, moving platforms, crumbling bridges,
## pressure switches + gates, environmental traps, and encounter barriers.


class MovingPlatform extends AnimatableBody2D:
	var _start_pos: Vector2 = Vector2.ZERO
	var _end_offset: Vector2 = Vector2(180.0, 0.0)
	var _speed: float = 1.15
	var _phase: float = 0.0
	var _size: Vector2 = Vector2(160.0, 22.0)
	var _color: Color = Color(0.45, 0.56, 0.68)

	func setup(pos: Vector2, offset: Vector2, spd: float, plat_size: Vector2, col: Color, phase_off: float = 0.0) -> void:
		position = pos
		_start_pos = pos
		_end_offset = offset
		_speed = spd
		_size = plat_size
		_color = col
		_phase = phase_off
		sync_to_physics = true
		collision_layer = 1
		collision_mask = 0
		add_to_group("world")

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = _size
		cs.shape = rect
		cs.one_way_collision = true
		add_child(cs)

		var vis := ColorRect.new()
		vis.position = -_size * 0.5
		vis.size = _size
		vis.color = _color.darkened(0.32)
		add_child(vis)

		var trim := ColorRect.new()
		trim.position = Vector2(-_size.x * 0.5, -_size.y * 0.5)
		trim.size = Vector2(_size.x, 5.0)
		trim.color = _color.lightened(0.35)
		add_child(trim)

		for r_i in range(4):
			var rivet := ColorRect.new()
			rivet.size = Vector2(4.0, 4.0)
			rivet.position = Vector2(-_size.x * 0.42 + float(r_i) * (_size.x * 0.28), 0.0)
			rivet.color = _color.lightened(0.55)
			add_child(rivet)

	func _physics_process(delta: float) -> void:
		_phase += delta * _speed
		var t := 0.5 - 0.5 * cos(_phase)
		position = _start_pos + _end_offset * t


class FragilePlatform extends StaticBody2D:
	var _size: Vector2 = Vector2(128.0, 20.0)
	var _color: Color = Color(0.58, 0.72, 0.88)
	var _triggered: bool = false
	var _broken: bool = false
	var _timer: float = 0.0
	var _col_shape: CollisionShape2D
	var _vis: ColorRect

	func setup(pos: Vector2, plat_size: Vector2, col: Color) -> void:
		position = pos
		_size = plat_size
		_color = col
		collision_layer = 1
		collision_mask = 0
		add_to_group("world")

	func _ready() -> void:
		_col_shape = CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = _size
		_col_shape.shape = rect
		_col_shape.one_way_collision = true
		add_child(_col_shape)

		_vis = ColorRect.new()
		_vis.position = -_size * 0.5
		_vis.size = _size
		_vis.color = _color.darkened(0.18)
		add_child(_vis)
		var cracks := ColorRect.new()
		cracks.position = Vector2(-_size.x * 0.45, -2.0)
		cracks.size = Vector2(_size.x * 0.9, 3.0)
		cracks.color = Color(0.12, 0.14, 0.18, 0.65)
		_vis.add_child(cracks)

		var sensor := Area2D.new()
		sensor.collision_layer = 0
		sensor.collision_mask = 2
		var scs := CollisionShape2D.new()
		var srect := RectangleShape2D.new()
		srect.size = Vector2(_size.x - 8.0, 14.0)
		scs.shape = srect
		scs.position = Vector2(0.0, -_size.y * 0.5 - 6.0)
		sensor.add_child(scs)
		sensor.body_entered.connect(_on_stepped)
		add_child(sensor)

	func _on_stepped(body: Node2D) -> void:
		if not _triggered and not _broken and body.is_in_group("player"):
			_triggered = true
			_timer = 0.65

	func _physics_process(delta: float) -> void:
		if _triggered and not _broken:
			_timer -= delta
			_vis.position.x = -_size.x * 0.5 + sin(Time.get_ticks_msec() * 0.08) * 3.0
			if _timer <= 0.0:
				_broken = true
				_triggered = false
				_timer = 2.6
				_col_shape.set_deferred("disabled", true)
				_vis.modulate.a = 0.18
		elif _broken:
			_timer -= delta
			if _timer <= 0.0:
				_broken = false
				_col_shape.set_deferred("disabled", false)
				_vis.position.x = -_size.x * 0.5
				_vis.modulate.a = 1.0


class LockedGate extends StaticBody2D:
	var gate_id: String = ""
	var _size: Vector2 = Vector2(36.0, 192.0)
	var _color: Color = Color(0.85, 0.52, 0.24)
	var _opened: bool = false
	var _col: CollisionShape2D
	var _vis: ColorRect

	func setup(p_id: String, pos: Vector2, gate_size: Vector2, col: Color) -> void:
		gate_id = p_id
		position = pos
		_size = gate_size
		_color = col
		collision_layer = 1
		collision_mask = 0
		add_to_group("world")

	func _ready() -> void:
		_col = CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = _size
		_col.shape = r
		add_child(_col)

		_vis = ColorRect.new()
		_vis.position = -_size * 0.5
		_vis.size = _size
		_vis.color = _color.darkened(0.18)
		add_child(_vis)
		var cracks := ColorRect.new()
		cracks.position = Vector2(-_size.x * 0.45, -2.0)
		cracks.size = Vector2(_size.x * 0.9, 3.0)
		cracks.color = Color(0.12, 0.14, 0.18, 0.65)
		_vis.add_child(cracks)

	func open_gate() -> void:
		if _opened:
			return
		_opened = true
		_col.set_deferred("disabled", true)
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - _size.y * 0.9, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_vis, "modulate:a", 0.25, 0.35)


class MechanismSwitch extends Area2D:
	signal activated(switch_id: String)
	var switch_id: String = ""
	var _color: Color = Color(0.95, 0.72, 0.25)
	var _used: bool = false
	var _linked_gate: LockedGate = null
	var _vis: ColorRect
	var _lbl: Label

	func setup(p_id: String, pos: Vector2, col: Color, gate: LockedGate = null) -> void:
		switch_id = p_id
		position = pos
		_color = col
		_linked_gate = gate
		collision_layer = 32
		collision_mask = 2

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(44.0, 44.0)
		cs.shape = r
		add_child(cs)

		_vis = ColorRect.new()
		_vis.position = Vector2(-14.0, -14.0)
		_vis.size = Vector2(28.0, 28.0)
		_vis.color = _color
		add_child(_vis)

		_lbl = Label.new()
		_lbl.text = "MECANISMO"
		_lbl.position = Vector2(-38.0, -34.0)
		_lbl.add_theme_font_size_override("font_size", 10)
		_lbl.add_theme_color_override("font_color", _color.lightened(0.4))
		add_child(_lbl)

		body_entered.connect(_on_body_entered)

	func _on_body_entered(body: Node2D) -> void:
		if not _used and body.is_in_group("player"):
			_used = true
			_vis.color = Color(0.28, 0.92, 0.56)
			_lbl.text = "ACTIVADO ✓"
			if _linked_gate != null and is_instance_valid(_linked_gate):
				_linked_gate.open_gate()
			activated.emit(switch_id)


class BiomeTrapHazard extends Area2D:
	signal trap_triggered(kind: String)
	var _kind: String = "spikes" # spikes | laser_pulse | falling_debris | poison_vent | frost_geyser
	var _size: Vector2 = Vector2(64.0, 28.0)
	var _color: Color = Color(0.92, 0.25, 0.30)
	var _damage: int = 16
	var _cycle: float = 0.0
	var _active: bool = true
	var _vis: ColorRect

	func setup(p_kind: String, pos: Vector2, trap_size: Vector2, col: Color, dmg: int = 16, phase_off: float = 0.0) -> void:
		_kind = p_kind
		position = pos
		_size = trap_size
		_color = col
		_damage = dmg
		_cycle = phase_off
		collision_layer = 0
		collision_mask = 2

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = _size
		cs.shape = r
		add_child(cs)

		_vis = ColorRect.new()
		_vis.position = -_size * 0.5
		_vis.size = _size
		_vis.color = _color.darkened(0.5)
		_vis.visible = false # Drawn with gothic spikes/vents/lasers via _draw()
		add_child(_vis)
		body_entered.connect(_on_body_entered)
		queue_redraw()

	func _draw() -> void:
		var hw := _size.x * 0.5
		var hh := _size.y * 0.5
		var alpha := 0.92 if _active else 0.24
		draw_rect(Rect2(-hw, hh - 6.0, _size.x, 6.0), Color(0.16, 0.18, 0.22, 0.92))
		if _kind == "spikes" or _kind == "falling_debris":
			var tooth_w := _size.x / 5.0
			for ti in range(5):
				var x0 := -hw + float(ti) * tooth_w
				var pts := PackedVector2Array([
					Vector2(x0, hh - 5.0),
					Vector2(x0 + tooth_w * 0.5, -hh),
					Vector2(x0 + tooth_w, hh - 5.0),
				])
				draw_colored_polygon(pts, Color(_color.r, _color.g, _color.b, alpha))
		elif _kind == "poison_vent" or _kind == "frost_geyser":
			draw_rect(Rect2(-hw + 4.0, hh - 10.0, _size.x - 8.0, 10.0), Color(_color.r * 0.5, _color.g * 0.5, _color.b * 0.5, 0.88))
			for pi in range(4):
				var px := -hw + 10.0 + float(pi) * 14.0
				draw_circle(Vector2(px, -4.0 if _active else 4.0), 5.0 if _active else 2.5, Color(_color.r, _color.g, _color.b, alpha * 0.85))
		else:
			draw_rect(Rect2(-hw, -hh, 6.0, _size.y), Color(0.32, 0.36, 0.42))
			draw_rect(Rect2(hw - 6.0, -hh, 6.0, _size.y), Color(0.32, 0.36, 0.42))
			draw_line(Vector2(-hw + 4.0, 0.0), Vector2(hw - 4.0, 0.0), Color(_color.r, _color.g, _color.b, alpha), 4.0 if _active else 1.5)

	func _physics_process(delta: float) -> void:
		if _kind in ["laser_pulse", "poison_vent", "frost_geyser", "falling_debris"]:
			_cycle += delta
			var mod_t := fmod(_cycle, 3.2)
			var now_active := mod_t > 1.35
			if now_active != _active:
				_active = now_active
				queue_redraw()
			if _active:
				for b in get_overlapping_bodies():
					_apply_trap_hit(b)

	func _on_body_entered(body: Node2D) -> void:
		if _active:
			_apply_trap_hit(body)

	func _apply_trap_hit(body: Node2D) -> void:
		if body != null and body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(_damage)
			if _kind == "frost_geyser" and body.has_method("apply_status_effect"):
				body.apply_status_effect("chill")
			elif _kind == "poison_vent" and body.has_method("apply_status_effect"):
				body.apply_status_effect("burn")
			trap_triggered.emit(_kind)
