extends Control

## 10-Branch / 120-Node Pan & Zoom RPG Skill Tree:
## - Non-overlapping spatial layout across all 10 branches (120 talents).
## - Real bezier prerequisite curves drawn dynamically behind nodes.
## - Enforces required_level, prerequisite talents, point cost, and active style synergies.
## - Supports both standalone Menu scene and Contextual In-Game Pause Overlay.

signal close_requested

const BRANCH_ORDER := [
	"SURVIVAL", "COMBAT", "AGILITY", "DEFENSE", "UNARMED",
	"WEAPONS", "RANGED", "ENERGY", "SUPPORT", "THRESHOLD"
]

const BRANCH_META := {
	"SURVIVAL": {"label": "Supervivencia", "color": Color(0.24, 0.86, 0.48), "icon": "res://assets/icons/medieval/Potions/potion_009_large_green.png"},
	"COMBAT": {"label": "Combate y Fuerza", "color": Color(0.95, 0.32, 0.36), "icon": "res://assets/icons/medieval/Weapons/weapons_001_sword.png"},
	"AGILITY": {"label": "Agilidad", "color": Color(0.28, 0.72, 0.98), "icon": "res://assets/icons/rpg_props/feathers_01.png"},
	"DEFENSE": {"label": "Defensa", "color": Color(0.76, 0.78, 0.86), "icon": "res://assets/icons/medieval/Armor/armor_002_iron_shield.png"},
	"UNARMED": {"label": "Artes Marciales", "color": Color(0.96, 0.74, 0.24), "icon": "res://assets/icons/medieval/Weapons/weapons_004_stone_hammer.png"},
	"WEAPONS": {"label": "Armas", "color": Color(0.92, 0.50, 0.26), "icon": "res://assets/icons/medieval/Weapons/weapons_001_sword.png"},
	"RANGED": {"label": "Distancia", "color": Color(0.38, 0.90, 0.92), "icon": "res://assets/icons/rpg_props/eyeball_01.png"},
	"ENERGY": {"label": "Energía", "color": Color(0.74, 0.44, 0.98), "icon": "res://assets/icons/rpg_props/magic_dust_01.png"},
	"SUPPORT": {"label": "Apoyo", "color": Color(0.95, 0.69, 0.18), "icon": "res://assets/icons/medieval/Tools/tools_034_cross.png"},
	"THRESHOLD": {"label": "Umbral", "color": Color(0.92, 0.26, 0.68), "icon": "res://assets/icons/medieval/Materials/materials_023_diamond.png"},
}

const NODE_W := 188.0
const NODE_H := 88.0
const COL_STEP := 214.0
const ROW_STEP := 118.0
const LANE_W := 680.0
const LANE_H := 820.0

@onready var lbl_title: Label = $MainVBox/Header/HeaderHBox/Title
@onready var lbl_points: Label = $MainVBox/Header/HeaderHBox/PointsLabel
@onready var btn_back: Button = $MainVBox/Header/HeaderHBox/BtnBack
@onready var main_vbox: VBoxContainer = $MainVBox
@onready var legacy_scroll: ScrollContainer = $MainVBox/Scroll

var _in_game_overlay: bool = false
var _selected_branch_filter: String = "ALL"
var _search_query: String = ""
var _selected_skill_id: String = "surv_1"
var _zoom_level: float = 0.85
var _pan_offset: Vector2 = Vector2(28.0, 24.0)
var _dragging: bool = false

var _branch_pills_hbox: HBoxContainer
var _search_edit: LineEdit
var _lbl_zoom: Label
var _graph_clip: Control
var _graph_layer: Control
var _edge_drawer: GraphEdgeLayer
var _branch_origin: Dictionary = {}
var _node_centers: Dictionary = {} # skill_id -> Vector2 in graph_layer coords
var _node_cards: Dictionary = {} # skill_id -> Button

# Inspector widgets
var _insp_panel: PanelContainer
var _insp_title: Label
var _insp_branch: Label
var _insp_status: Label
var _insp_desc: Label
var _insp_reqs: RichTextLabel
var _insp_synergy: RichTextLabel
var _btn_unlock: Button


class GraphEdgeLayer extends Control:
	var owner_tree: Control

	func _draw() -> void:
		if owner_tree == null:
			return
		owner_tree._draw_dependency_edges(self)


func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_back.text = "PAUSA" if _in_game_overlay else "VOLVER AL MENÚ"
	StyledButton.apply(btn_back, StyledButton.VariantKind.NAV)
	if is_instance_valid(legacy_scroll):
		legacy_scroll.visible = false
	_build_workspace_ui()
	_rebuild_graph()
	_refresh_inspector()
	_apply_responsive_layout()
	ResponsiveLayout.bind_resize(self, _apply_responsive_layout)
	if not _in_game_overlay:
		UIAnimator.animate_panel_enter(main_vbox, Vector2(0.0, 14.0), 0.24)


func setup_context(is_in_game_overlay: bool) -> void:
	_in_game_overlay = is_in_game_overlay
	if is_instance_valid(btn_back):
		btn_back.text = "PAUSA" if is_in_game_overlay else "VOLVER AL MENÚ"


func _apply_responsive_layout() -> void:
	var m := ResponsiveLayout.get_metrics(self)
	var vp: Vector2 = m["size"]
	ResponsiveLayout.apply_screen_frame(main_vbox, self, 1560.0)
	var usable_w := minf(vp.x - float(m["margin_x"]) * 2.0, 1560.0)
	if is_instance_valid(_insp_panel):
		_insp_panel.custom_minimum_size = Vector2(clampf(usable_w * 0.27, 250.0, 360.0), 0.0)
	if is_instance_valid(_search_edit):
		_search_edit.custom_minimum_size = Vector2(clampf(usable_w * 0.14, 120.0, 210.0), 32.0)


func _on_back_pressed() -> void:
	AudioManager.play_ui_click()
	SaveManager.save_game()
	if _in_game_overlay:
		close_requested.emit()
	else:
		GameManager.return_to_previous_or_menu()


func _unhandled_input(event: InputEvent) -> void:
	if _in_game_overlay and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _build_workspace_ui() -> void:
	lbl_title.text = "ÁRBOL DE TALENTOS DEL UMBRAL (10 RAMAS • %d NODOS)" % ProgressionManager.skills.size()

	# Toolbar: Filter pills + Search + Zoom controls
	var toolbar := PanelContainer.new()
	AnimatedPanel.apply(toolbar, UIAnimator.COL_GOLD.darkened(0.3), Color(0.05, 0.055, 0.09, 0.90))
	main_vbox.add_child(toolbar)

	var t_vbox := VBoxContainer.new()
	t_vbox.add_theme_constant_override("separation", 6)
	toolbar.add_child(t_vbox)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	t_vbox.add_child(top_bar)

	var pills_scroll := ScrollContainer.new()
	pills_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pills_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pills_scroll.custom_minimum_size = Vector2(0, 34)
	top_bar.add_child(pills_scroll)

	_branch_pills_hbox = HBoxContainer.new()
	_branch_pills_hbox.add_theme_constant_override("separation", 6)
	pills_scroll.add_child(_branch_pills_hbox)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Buscar talento..."
	_search_edit.custom_minimum_size = Vector2(180, 32)
	_search_edit.text_changed.connect(func(txt: String) -> void:
		_search_query = txt.strip_edges().to_lower()
		_rebuild_graph()
	)
	top_bar.add_child(_search_edit)

	var btn_z_out := Button.new()
	btn_z_out.text = "-"
	btn_z_out.custom_minimum_size = Vector2(32, 32)
	StyledButton.apply(btn_z_out, StyledButton.VariantKind.SECONDARY)
	btn_z_out.pressed.connect(func() -> void: _set_zoom(_zoom_level - 0.12))
	top_bar.add_child(btn_z_out)

	_lbl_zoom = Label.new()
	_lbl_zoom.text = "85%"
	_lbl_zoom.custom_minimum_size = Vector2(46, 0)
	_lbl_zoom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_bar.add_child(_lbl_zoom)

	var btn_z_in := Button.new()
	btn_z_in.text = "+"
	btn_z_in.custom_minimum_size = Vector2(32, 32)
	StyledButton.apply(btn_z_in, StyledButton.VariantKind.SECONDARY)
	btn_z_in.pressed.connect(func() -> void: _set_zoom(_zoom_level + 0.12))
	top_bar.add_child(btn_z_in)

	var btn_center := Button.new()
	btn_center.text = "CENTRAR"
	btn_center.custom_minimum_size = Vector2(88, 32)
	StyledButton.apply(btn_center, StyledButton.VariantKind.NAV)
	btn_center.pressed.connect(_center_on_active_filter)
	top_bar.add_child(btn_center)

	# Split: Pan/Zoom Graph Canvas (left) + Selected Talent Inspector (right)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	main_vbox.add_child(split)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	AnimatedPanel.apply(canvas_frame, Color(0.32, 0.28, 0.20, 0.8), Color(0.03, 0.035, 0.06, 0.96))
	split.add_child(canvas_frame)

	_graph_clip = Control.new()
	_graph_clip.clip_contents = true
	_graph_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph_clip.gui_input.connect(_on_canvas_gui_input)
	canvas_frame.add_child(_graph_clip)

	_graph_layer = Control.new()
	_graph_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_graph_layer.position = _pan_offset
	_graph_layer.scale = Vector2(_zoom_level, _zoom_level)
	_graph_clip.add_child(_graph_layer)

	_edge_drawer = GraphEdgeLayer.new()
	_edge_drawer.owner_tree = self
	_edge_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge_drawer.custom_minimum_size = Vector2(LANE_W * 5.0 + 160.0, LANE_H * 2.0 + 160.0)
	_edge_drawer.size = _edge_drawer.custom_minimum_size
	_graph_layer.add_child(_edge_drawer)

	# Right Inspector Panel
	_insp_panel = PanelContainer.new()
	_insp_panel.custom_minimum_size = Vector2(340, 0)
	_insp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	AnimatedPanel.apply(_insp_panel, UIAnimator.COL_GOLD, Color(0.055, 0.06, 0.095, 0.95))
	split.add_child(_insp_panel)

	var insp_scroll := ScrollContainer.new()
	insp_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_insp_panel.add_child(insp_scroll)

	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 10)
	insp_scroll.add_child(iv)

	_insp_branch = Label.new()
	_insp_branch.add_theme_font_size_override("font_size", 12)
	iv.add_child(_insp_branch)

	_insp_title = Label.new()
	_insp_title.add_theme_font_size_override("font_size", 20)
	_insp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(_insp_title)

	_insp_status = Label.new()
	_insp_status.add_theme_font_size_override("font_size", 13)
	iv.add_child(_insp_status)

	_insp_desc = Label.new()
	_insp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc.add_theme_color_override("font_color", Color(0.88, 0.90, 0.95))
	iv.add_child(_insp_desc)

	_insp_reqs = RichTextLabel.new()
	_insp_reqs.fit_content = true
	_insp_reqs.bbcode_enabled = true
	iv.add_child(_insp_reqs)

	_insp_synergy = RichTextLabel.new()
	_insp_synergy.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_insp_synergy.bbcode_enabled = true
	iv.add_child(_insp_synergy)

	var hint_lbl := Label.new()
	hint_lbl.text = "Arrastra el mapa o usa la rueda del ratón para explorar."
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
	iv.add_child(hint_lbl)

	_btn_unlock = Button.new()
	_btn_unlock.custom_minimum_size = Vector2(0, 44)
	StyledButton.apply(_btn_unlock, StyledButton.VariantKind.PRIMARY)
	_btn_unlock.pressed.connect(_on_unlock_selected)
	iv.add_child(_btn_unlock)


func _populate_branch_pills() -> void:
	for c in _branch_pills_hbox.get_children():
		c.queue_free()

	var total_un := ProgressionManager.unlocked_skills.size()
	var total_all := ProgressionManager.skills.size()
	var b_all := Button.new()
	b_all.text = "TODAS (%d/%d)" % [total_un, total_all]
	StyledButton.apply(b_all, StyledButton.VariantKind.PRIMARY if _selected_branch_filter == "ALL" else StyledButton.VariantKind.SECONDARY)
	b_all.pressed.connect(func() -> void:
		_selected_branch_filter = "ALL"
		_rebuild_graph()
		_center_on_active_filter()
	)
	_branch_pills_hbox.add_child(b_all)

	for bk: String in BRANCH_ORDER:
		var meta: Dictionary = BRANCH_META[bk]
		var un := 0
		var tot := 0
		for sk in ProgressionManager.skills:
			if sk.branch == bk:
				tot += 1
				if ProgressionManager.has_skill(sk.id):
					un += 1
		var pb := Button.new()
		pb.text = "%s (%d/%d)" % [str(meta["label"]), un, tot]
		StyledButton.apply(pb, StyledButton.VariantKind.PRIMARY if _selected_branch_filter == bk else StyledButton.VariantKind.SECONDARY)
		pb.pressed.connect(func() -> void:
			_selected_branch_filter = bk
			_rebuild_graph()
			_center_on_active_filter()
		)
		_branch_pills_hbox.add_child(pb)


func _rebuild_graph() -> void:
	lbl_points.text = "Puntos Disponibles: %d  •  Nivel %d  •  Desbloqueados: %d/%d" % [
		ProgressionManager.available_skill_points,
		ProgressionManager.level,
		ProgressionManager.unlocked_skills.size(),
		ProgressionManager.skills.size(),
	]
	_populate_branch_pills()

	for c in _graph_layer.get_children():
		if c != _edge_drawer:
			c.queue_free()
	_node_cards.clear()
	_node_centers.clear()
	_branch_origin.clear()

	# Place non-overlapping 10-Branch Spatial Map (5 lanes x 2 rows when ALL, single focused lane when filtered)
	var active_branches := BRANCH_ORDER if _selected_branch_filter == "ALL" else [_selected_branch_filter]
	var cur_style := CombatStyleRegistry.normalize_style_id(SaveManager.selected_character_id)

	for b_idx in range(active_branches.size()):
		var b_key: String = active_branches[b_idx]
		var meta: Dictionary = BRANCH_META[b_key]
		var col_c: Color = meta["color"]
		var grid_col := b_idx % 5
		var grid_row := b_idx / 5
		var origin := Vector2(36.0 + float(grid_col) * LANE_W, 36.0 + float(grid_row) * LANE_H)
		_branch_origin[b_key] = origin

		var lane_header := Label.new()
		lane_header.text = str(meta["label"]).to_upper()
		lane_header.position = origin + Vector2(8.0, 0.0)
		lane_header.add_theme_font_size_override("font_size", 18)
		lane_header.add_theme_color_override("font_color", col_c)
		_graph_layer.add_child(lane_header)

		for sk in ProgressionManager.skills:
			if sk.branch != b_key:
				continue
			var pos_xy := origin + Vector2(18.0 + float(sk.col) * COL_STEP, 38.0 + float(sk.row) * ROW_STEP)
			_node_centers[sk.id] = pos_xy + Vector2(NODE_W * 0.5, NODE_H * 0.5)

			var unlocked := ProgressionManager.has_skill(sk.id)
			var can := ProgressionManager.can_unlock_skill(sk.id)
			var is_match := _search_query.is_empty() or _search_query in sk.name.to_lower() or _search_query in sk.description.to_lower()
			var has_syn := cur_style in sk.synergy_styles

			var card := Button.new()
			card.position = pos_xy
			card.size = Vector2(NODE_W, NODE_H)
			card.clip_text = true
			var syn_mark := "★ " if has_syn else ""
			var state_tag := " ✓" if unlocked else (" [LISTO]" if can else " [Nv.%d]" % sk.required_level)
			card.text = "%s%s\nT%d • %d pt%s" % [syn_mark, sk.name, sk.tier, sk.cost, state_tag]
			card.add_theme_font_size_override("font_size", 12)
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(6)
			sb.set_border_width_all(3 if sk.id == _selected_skill_id else 2)
			sb.bg_color = col_c.darkened(0.65) if unlocked else (Color(0.14, 0.12, 0.08, 0.96) if can else Color(0.08, 0.09, 0.13, 0.92))
			sb.border_color = Color.WHITE if sk.id == _selected_skill_id else (col_c if unlocked else (UIAnimator.COL_GOLD if can else Color(0.28, 0.32, 0.42)))
			card.add_theme_stylebox_override("normal", sb)
			card.add_theme_stylebox_override("hover", sb)
			card.add_theme_stylebox_override("pressed", sb)
			card.add_theme_stylebox_override("focus", sb)
			if not is_match:
				card.modulate.a = 0.25
			card.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				_selected_skill_id = sk.id
				_refresh_inspector()
				_rebuild_graph()
			)
			_graph_layer.add_child(card)
			_node_cards[sk.id] = card

	_edge_drawer.queue_redraw()


func _draw_dependency_edges(canvas: Control) -> void:
	var active_branches := BRANCH_ORDER if _selected_branch_filter == "ALL" else [_selected_branch_filter]
	for b_idx in range(active_branches.size()):
		var b_key: String = active_branches[b_idx]
		var origin: Vector2 = _branch_origin.get(b_key, Vector2.ZERO)
		var b_col: Color = BRANCH_META[b_key]["color"]
		canvas.draw_rect(Rect2(origin, Vector2(LANE_W - 24.0, LANE_H - 28.0)), Color(b_col.r, b_col.g, b_col.b, 0.05), true)
		canvas.draw_rect(Rect2(origin, Vector2(LANE_W - 24.0, LANE_H - 28.0)), Color(b_col.r, b_col.g, b_col.b, 0.28), false, 2.0)

	for sk in ProgressionManager.skills:
		if sk.required.is_empty():
			continue
		if not _node_centers.has(sk.id) or not _node_centers.has(sk.required):
			continue
		var p_from: Vector2 = _node_centers[sk.required]
		var p_to: Vector2 = _node_centers[sk.id]
		var branch_col: Color = BRANCH_META.get(sk.branch, {}).get("color", Color.WHITE)
		var edge_col := branch_col if ProgressionManager.has_skill(sk.id) else (UIAnimator.COL_GOLD if ProgressionManager.has_skill(sk.required) else Color(0.32, 0.36, 0.48, 0.72))
		var width := 3.5 if ProgressionManager.has_skill(sk.id) else 2.2
		var mid := Vector2(p_from.x, (p_from.y + p_to.y) * 0.5)
		var mid2 := Vector2(p_to.x, (p_from.y + p_to.y) * 0.5)
		canvas.draw_polyline(PackedVector2Array([p_from, mid, mid2, p_to]), edge_col, width, true)


func _refresh_inspector() -> void:
	var sk: DataModels.SkillData = ProgressionManager.skills_by_id.get(_selected_skill_id, null)
	if sk == null:
		return
	var meta: Dictionary = BRANCH_META.get(sk.branch, {})
	var b_col: Color = meta.get("color", UIAnimator.COL_GOLD)
	_insp_branch.text = "%s  •  TIER %d" % [str(meta.get("label", sk.branch)).to_upper(), sk.tier]
	_insp_branch.add_theme_color_override("font_color", b_col)
	_insp_title.text = sk.name
	_insp_desc.text = sk.description

	var unlocked := ProgressionManager.has_skill(sk.id)
	var lvl_ok := ProgressionManager.level >= sk.required_level
	var pts_ok := ProgressionManager.available_skill_points >= sk.cost
	var req_ok := sk.required.is_empty() or ProgressionManager.has_skill(sk.required)
	var req_name := "Ninguno" if sk.required.is_empty() else str(ProgressionManager.skills_by_id.get(sk.required).name)

	if unlocked:
		_insp_status.text = "ESTADO: DESBLOQUEADO ✓"
		_insp_status.add_theme_color_override("font_color", Color(0.36, 0.94, 0.58))
	elif lvl_ok and pts_ok and req_ok:
		_insp_status.text = "ESTADO: LISTO PARA DESBLOQUEAR"
		_insp_status.add_theme_color_override("font_color", UIAnimator.COL_GOLD)
	else:
		_insp_status.text = "ESTADO: BLOQUEADO"
		_insp_status.add_theme_color_override("font_color", Color(0.95, 0.42, 0.42))

	var col_lvl := "#5cf28c" if lvl_ok else "#ff6b6b"
	var col_pts := "#5cf28c" if pts_ok else "#ff6b6b"
	var col_req := "#5cf28c" if req_ok else "#ff6b6b"
	var total_cur := ProgressionManager.get_skill_effect(sk.effect_type) if not sk.effect_type.is_empty() else 0.0
	_insp_reqs.text = "\n".join([
		"[color=%s]• Nivel requerido: Nv.%d (Actual: %d)[/color]" % [col_lvl, sk.required_level, ProgressionManager.level],
		"[color=%s]• Coste: %d punto(s) (Disponibles: %d)[/color]" % [col_pts, sk.cost, ProgressionManager.available_skill_points],
		"[color=%s]• Prerrequisito: %s[/color]" % [col_req, req_name],
		"[color=#9ecfff]• Acumulado actual en rama (%s): %.2f[/color]" % [sk.effect_type, total_cur],
	])

	var cur_style := CombatStyleRegistry.normalize_style_id(SaveManager.selected_character_id)
	var cur_style_name := str(CombatStyleRegistry.get_style(cur_style).get("name", cur_style))
	var syn_names: PackedStringArray = []
	for sid in sk.synergy_styles:
		syn_names.append(str(CombatStyleRegistry.get_style(sid).get("name", sid)))
	var has_syn := cur_style in sk.synergy_styles
	var syn_hdr := "[color=#ffd55a][b]★ SINERGIA ACTIVA (+15%% efecto con %s)[/b][/color]" % cur_style_name if has_syn else "[color=#9ca3af]Estilos con sinergia (+15%):[/color]"
	_insp_synergy.text = syn_hdr + "\n" + ", ".join(syn_names)

	if unlocked:
		_btn_unlock.text = "TALENTO ACTIVO ✓"
		_btn_unlock.disabled = true
	elif lvl_ok and pts_ok and req_ok:
		_btn_unlock.text = "DESBLOQUEAR (%d pts)" % sk.cost
		_btn_unlock.disabled = false
	else:
		_btn_unlock.text = "REQUISITOS INCOMPLETOS"
		_btn_unlock.disabled = true


func _on_unlock_selected() -> void:
	if ProgressionManager.unlock_skill(_selected_skill_id):
		AudioManager.play_sfx("res://assets/audio/sound_effects/secret_unlock.wav")
		_rebuild_graph()
		_refresh_inspector()


func _set_zoom(z: float) -> void:
	_zoom_level = clampf(z, 0.45, 1.45)
	_graph_layer.scale = Vector2(_zoom_level, _zoom_level)
	_lbl_zoom.text = "%d%%" % int(round(_zoom_level * 100.0))


func _center_on_active_filter() -> void:
	_pan_offset = Vector2(24.0, 16.0)
	_graph_layer.position = _pan_offset
	if _selected_branch_filter != "ALL":
		_set_zoom(0.92)


func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_zoom(_zoom_level + 0.08)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_zoom(_zoom_level - 0.08)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_pan_offset += mm.relative
		_graph_layer.position = _pan_offset


func get_layout_overlap_count() -> int:
	var rects: Array[Rect2] = []
	for k: String in _node_cards.keys():
		var c: Control = _node_cards[k]
		rects.append(Rect2(c.position, c.size))
	var overlaps := 0
	for i in range(rects.size()):
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				overlaps += 1
	return overlaps
