class_name ResponsiveLayout
extends RefCounted

## Centralized Responsive UI & Multi-Aspect Adaptation System for ECLIPSE: El Último Umbral.
## Supports 16:9 (1280x720..2560x1440), 21:9 (2560x1080..3440x1440), 16:10 (1280x800),
## 4:3 (1024x768), dynamic UI scaling, and arbitrary live window resizing.

enum Breakpoint {
	COMPACT,
	STANDARD,
	ULTRAWIDE,
}


static func get_viewport_size(node: Node) -> Vector2:
	if node == null or not is_instance_valid(node):
		return Vector2(1280.0, 720.0)
	var vp := node.get_viewport()
	if vp != null:
		var r := vp.get_visible_rect().size
		if r.x > 0.0 and r.y > 0.0:
			return r
	if node is Control:
		var cr := (node as Control).get_viewport_rect().size
		if cr.x > 0.0 and cr.y > 0.0:
			return cr
	return Vector2(1280.0, 720.0)


static func get_metrics(node: Node) -> Dictionary:
	var vp := get_viewport_size(node)
	var w := vp.x
	var h := vp.y
	var aspect := w / maxf(1.0, h)
	var bp := Breakpoint.STANDARD
	if w < 1100.0 or h < 640.0:
		bp = Breakpoint.COMPACT
	elif aspect >= 2.02 or w >= 1580.0:
		bp = Breakpoint.ULTRAWIDE
	var margin_x := clampi(int(round(w * 0.022)), 14, 40)
	var margin_y := clampi(int(round(h * 0.024)), 12, 28)
	return {
		"size": vp,
		"w": w,
		"h": h,
		"aspect": aspect,
		"breakpoint": bp,
		"is_compact": bp == Breakpoint.COMPACT,
		"is_tall": aspect < 1.68,
		"is_ultrawide": aspect >= 2.02,
		"margin_x": margin_x,
		"margin_y": margin_y,
		"content_max_w": minf(w - float(margin_x) * 2.0, 1520.0),
	}


static func bind_resize(node: Node, callback: Callable) -> void:
	if node == null or not is_instance_valid(node) or not callback.is_valid():
		return
	var vp := node.get_viewport()
	if vp != null and not vp.size_changed.is_connected(callback):
		vp.size_changed.connect(callback)


static func apply_screen_frame(container: Control, owner_node: Node, max_content_w: float = 1520.0) -> void:
	if container == null or not is_instance_valid(container):
		return
	var m := get_metrics(owner_node)
	var w := float(m["w"])
	var mx := float(m["margin_x"])
	var my := float(m["margin_y"])
	var usable_w := minf(w - mx * 2.0, max_content_w)
	var side_pad := maxf(mx, (w - usable_w) * 0.5)

	container.anchor_left = 0.0
	container.anchor_top = 0.0
	container.anchor_right = 1.0
	container.anchor_bottom = 1.0
	container.offset_left = side_pad
	container.offset_top = my
	container.offset_right = -side_pad
	container.offset_bottom = -my


static func fit_modal(panel: Control, owner_node: Node, max_w: float, target_h: float = 0.0, w_ratio: float = 0.88, h_ratio: float = 0.86) -> Vector2:
	if panel == null or not is_instance_valid(panel):
		return Vector2(max_w, target_h)
	var vp := get_viewport_size(owner_node)
	var final_w := clampf(minf(max_w, vp.x * w_ratio), minf(260.0, vp.x * 0.94), vp.x * 0.94)
	var final_h := 0.0
	if target_h > 0.0:
		final_h = clampf(minf(target_h, vp.y * h_ratio), minf(200.0, vp.y * 0.90), vp.y * 0.92)
	panel.custom_minimum_size = Vector2(final_w, final_h)
	return Vector2(final_w, final_h)


static func compute_grid_columns(avail_width: float, ideal_cell_w: float, sep: float, min_cols: int = 1, max_cols: int = 6) -> int:
	if avail_width <= 0.0:
		return min_cols
	return clampi(int(floor((avail_width + sep) / maxf(100.0, ideal_cell_w + sep))), min_cols, max_cols)


static func fit_cover_rect(ctrl: Control, vp_size: Vector2, tex_aspect: float = 16.0 / 9.0, overscan: float = 0.0) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var target_w := vp_size.x + overscan * 2.0
	var target_h := vp_size.y + overscan * 2.0
	var safe_aspect := maxf(0.1, tex_aspect)
	var fill_w := target_w
	var fill_h := fill_w / safe_aspect
	if fill_h < target_h:
		fill_h = target_h
		fill_w = fill_h * safe_aspect
	ctrl.position = Vector2((vp_size.x - fill_w) * 0.5, (vp_size.y - fill_h) * 0.5)
	ctrl.size = Vector2(fill_w, fill_h)


static func fit_dialog(dlg: Window, owner_node: Node, w_ratio: float = 0.52, max_w: float = 620.0, h_ratio: float = 0.44, max_h: float = 340.0) -> void:
	if dlg == null or not is_instance_valid(dlg):
		return
	var vp := get_viewport_size(owner_node)
	var w := clampi(int(minf(max_w, vp.x * w_ratio)), 300, int(vp.x * 0.92))
	var h := clampi(int(minf(max_h, vp.y * h_ratio)), 180, int(vp.y * 0.88))
	dlg.size = Vector2i(w, h)
