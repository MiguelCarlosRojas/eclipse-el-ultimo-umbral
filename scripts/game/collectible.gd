extends Area2D

## Collectible pickups and interactive level objects (Health, Strawberry, Starter Weapon,
## Notes, Relics, Keys, Hidden Terminal, Morgue Door, Checkpoint Beacon, Exit Portal).

signal collected(kind: String, payload: String, spawn_index: int)

enum Kind {
	HEALTH,
	STRAWBERRY,
	NOTE,
	SPECIAL_ITEM,
	TERMINAL,
	MORGUE_DOOR,
	EXIT_PORTAL,
	HAZARD,
	CHECKPOINT,
	STARTER_WEAPON,
	PUZZLE_SEAL,
	LORE_SHRINE,
}

var kind: Kind = Kind.STRAWBERRY
var payload_id: String = ""
var spawn_index: int = -1
var requires_interact: bool = false
var _base_y: float = 0.0
var _phase: float = 0.0
var _player_near: bool = false
var _consumed: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel
@onready var aura: Sprite2D = $Aura


func setup(p_kind: Kind, pos: Vector2, p_payload: String = "", label_hint: String = "", p_index: int = -1) -> void:
	kind = p_kind
	payload_id = p_payload
	spawn_index = p_index
	global_position = pos
	_base_y = pos.y
	requires_interact = kind in [Kind.NOTE, Kind.TERMINAL, Kind.MORGUE_DOOR, Kind.EXIT_PORTAL, Kind.PUZZLE_SEAL, Kind.LORE_SHRINE]
	if is_inside_tree():
		_apply_kind_visuals(label_hint)
	else:
		ready.connect(func() -> void: _apply_kind_visuals(label_hint), CONNECT_ONE_SHOT)


func _apply_kind_visuals(label_hint: String) -> void:
	collision_layer = 32
	collision_mask = 2
	prompt_label.visible = false
	var tex_path := "res://assets/images/objects/strawberry.png"
	var aura_col := Color(0.95, 0.72, 0.20, 0.25)

	match kind:
		Kind.HEALTH:
			tex_path = "res://assets/images/objects/health_serum.png" if payload_id == "serum" else "res://assets/images/objects/health_vial.png"
			aura_col = Color(0.24, 0.90, 0.55, 0.30)
		Kind.STRAWBERRY:
			tex_path = "res://assets/images/objects/strawberry.png"
			aura_col = Color(1.0, 0.35, 0.45, 0.25)
		Kind.STARTER_WEAPON:
			var it_w: DataModels.ItemData = ProgressionManager.items_by_id.get(payload_id, null)
			tex_path = it_w.icon if (it_w != null and ResourceLoader.exists(it_w.icon)) else "res://assets/images/weapons/weapon_rusty_blade.png"
			aura_col = it_w.tint if it_w != null else Color(0.96, 0.78, 0.30, 0.48)
			aura_col.a = 0.48
		Kind.CHECKPOINT:
			tex_path = "res://assets/icons/medieval/Tools/tools_002_torch_lit.png"
			aura_col = Color(0.98, 0.75, 0.32, 0.42)
		Kind.NOTE:
			tex_path = "res://assets/images/objects/secret_note.png"
			aura_col = Color(0.98, 0.85, 0.40, 0.35)
			prompt_label.text = "[%s] Leer nota" % InputManager.get_key_label(&"interact")
		Kind.SPECIAL_ITEM:
			tex_path = "res://assets/images/objects/key_rusty.png" if payload_id.begins_with("key_") else "res://assets/images/objects/relic_item.png"
			aura_col = Color(0.98, 0.40, 0.75, 0.38)
		Kind.TERMINAL:
			tex_path = "res://assets/images/objects/horror_terminal.png"
			aura_col = Color(0.25, 0.96, 0.68, 0.38)
			prompt_label.text = "[%s] Activar terminal" % InputManager.get_key_label(&"interact")
		Kind.MORGUE_DOOR:
			tex_path = "res://assets/images/objects/horror_terminal.png"
			aura_col = Color(0.85, 0.25, 0.32, 0.40)
			prompt_label.text = "[%s] Abrir Morgue" % InputManager.get_key_label(&"interact")
		Kind.EXIT_PORTAL:
			tex_path = "res://assets/images/objects/portal_vortex.png"
			aura_col = Color(0.35, 0.80, 1.0, 0.45)
			prompt_label.text = "[%s] Avanzar Portal" % InputManager.get_key_label(&"interact")
		Kind.HAZARD:
			tex_path = "res://assets/images/objects/obstacle_egg_b.png" if payload_id == "alt" else "res://assets/images/objects/obstacle_egg_a.png"
			aura_col = Color(0.95, 0.15, 0.15, 0.25)
		Kind.PUZZLE_SEAL:
			tex_path = "res://assets/icons/rpg_props/crystal_01.png"
			aura_col = Color(0.32, 0.86, 1.0, 0.48)
			prompt_label.text = "[%s] Activar Sello Rúnico" % InputManager.get_key_label(&"interact")
		Kind.LORE_SHRINE:
			tex_path = "res://assets/icons/rpg_props/tome_01.png"
			aura_col = Color(0.96, 0.78, 0.34, 0.45)
			prompt_label.text = "[%s] Examinar Registro del Sector" % InputManager.get_key_label(&"interact")

	if not label_hint.is_empty():
		prompt_label.text = label_hint
	if ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if kind == Kind.EXIT_PORTAL:
			sprite.scale = Vector2(0.7, 0.7)
		elif kind == Kind.CHECKPOINT:
			sprite.scale = Vector2(0.85, 0.85)
		else:
			sprite.scale = Vector2(0.55, 0.55)
	aura.modulate = aura_col

	if ProgressionManager.has_skill("exp_1") and kind in [Kind.NOTE, Kind.SPECIAL_ITEM, Kind.TERMINAL, Kind.MORGUE_DOOR]:
		aura.modulate.a = 0.78
		aura.scale = Vector2(1.45, 1.45)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if _consumed:
		return
	_phase += delta * 3.2
	if kind == Kind.EXIT_PORTAL:
		sprite.rotation += delta * 1.4
	elif not (kind in [Kind.TERMINAL, Kind.MORGUE_DOOR, Kind.CHECKPOINT, Kind.HAZARD, Kind.PUZZLE_SEAL, Kind.LORE_SHRINE]):
		position.y = _base_y + sin(_phase) * 5.0
	if requires_interact and _player_near and Input.is_action_just_pressed(&"interact"):
		trigger_interact()


func _on_body_entered(body: Node2D) -> void:
	if _consumed or not body.is_in_group("player"):
		return
	if kind == Kind.HAZARD:
		if body.has_method("take_damage"):
			body.take_damage(15)
		return
	if kind == Kind.CHECKPOINT:
		_consumed = true
		sprite.modulate = Color(1.0, 0.95, 0.65)
		aura.modulate = Color(0.30, 0.95, 0.60, 0.60)
		collected.emit(_kind_name(), payload_id, spawn_index)
		return
	if requires_interact:
		_player_near = true
		prompt_label.visible = true
	else:
		_collect()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		prompt_label.visible = false


func trigger_interact() -> void:
	if _consumed:
		return
	if kind == Kind.TERMINAL or kind == Kind.MORGUE_DOOR or kind == Kind.EXIT_PORTAL:
		collected.emit(_kind_name(), payload_id, spawn_index)
		return
	_collect()


func _collect() -> void:
	_consumed = true
	collected.emit(_kind_name(), payload_id, spawn_index)
	queue_free()


func _kind_name() -> String:
	match kind:
		Kind.HEALTH: return "HEALTH"
		Kind.STRAWBERRY: return "STRAWBERRY"
		Kind.STARTER_WEAPON: return "STARTER_WEAPON"
		Kind.CHECKPOINT: return "CHECKPOINT"
		Kind.NOTE: return "NOTE"
		Kind.SPECIAL_ITEM: return "SPECIAL_ITEM"
		Kind.TERMINAL: return "TERMINAL"
		Kind.MORGUE_DOOR: return "MORGUE_DOOR"
		Kind.EXIT_PORTAL: return "EXIT_PORTAL"
		Kind.PUZZLE_SEAL: return "PUZZLE_SEAL"
		Kind.LORE_SHRINE: return "LORE_SHRINE"
		_: return "HAZARD"
