extends Node

## Runtime InputMap manager supporting rebinding, duplicate conflict detection,
## factory defaults reset, and persistent settings serialization.

signal bindings_changed

const ACTION_ORDER: Array[StringName] = [
	&"move_left",
	&"move_right",
	&"jump",
	&"attack",
	&"heavy_attack",
	&"dodge",
	&"special_ability",
	&"interact",
	&"use_item",
	&"open_inventory",
	&"open_map",
	&"open_skills",
	&"pause",
]

const ACTION_LABELS: Dictionary = {
	&"move_left": "Mover Izquierda",
	&"move_right": "Mover Derecha",
	&"jump": "Saltar",
	&"attack": "Ataque Ligero / Combo",
	&"heavy_attack": "Ataque Pesado / Secundario",
	&"dodge": "Esquivar / Dash",
	&"special_ability": "Habilidad Especial",
	&"interact": "Interactuar",
	&"use_item": "Usar Objeto",
	&"open_inventory": "Abrir Inventario",
	&"open_map": "Abrir Mapa",
	&"open_skills": "Árbol de Habilidades",
	&"pause": "Pausa",
}

const DEFAULT_KEYS: Dictionary = {
	&"move_left": KEY_LEFT,
	&"move_right": KEY_RIGHT,
	&"jump": KEY_SPACE,
	&"attack": KEY_Z,
	&"heavy_attack": KEY_V,
	&"dodge": KEY_SHIFT,
	&"special_ability": KEY_X,
	&"interact": KEY_E,
	&"use_item": KEY_C,
	&"open_inventory": KEY_I,
	&"open_map": KEY_M,
	&"open_skills": KEY_K,
	&"pause": KEY_ESCAPE,
}

const DEFAULT_JOYPAD_BUTTONS: Dictionary = {
	&"move_left": JOY_BUTTON_DPAD_LEFT,
	&"move_right": JOY_BUTTON_DPAD_RIGHT,
	&"jump": JOY_BUTTON_A,
	&"attack": JOY_BUTTON_X,
	&"heavy_attack": JOY_BUTTON_Y,
	&"dodge": JOY_BUTTON_B,
	&"special_ability": JOY_BUTTON_RIGHT_SHOULDER,
	&"interact": JOY_BUTTON_LEFT_SHOULDER,
	&"pause": JOY_BUTTON_START,
}

const BINDINGS_SCHEMA_VERSION := 2

var current_bindings: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_to_defaults()


func reset_to_defaults() -> void:
	current_bindings.clear()
	for action: StringName in DEFAULT_KEYS.keys():
		current_bindings[action] = int(DEFAULT_KEYS[action])
	apply_to_input_map()
	bindings_changed.emit()


func apply_to_input_map() -> void:
	for action: StringName in ACTION_ORDER:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var keycode := int(current_bindings.get(action, DEFAULT_KEYS[action]))
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode as Key
		ev.keycode = keycode as Key
		InputMap.action_add_event(action, ev)
		if DEFAULT_JOYPAD_BUTTONS.has(action):
			var jbtn := InputEventJoypadButton.new()
			jbtn.button_index = int(DEFAULT_JOYPAD_BUTTONS[action]) as JoyButton
			InputMap.action_add_event(action, jbtn)
		if action == &"move_left" or action == &"move_right":
			var jaxis := InputEventJoypadMotion.new()
			jaxis.axis = JOY_AXIS_LEFT_X
			jaxis.axis_value = -1.0 if action == &"move_left" else 1.0
			InputMap.action_add_event(action, jaxis)


func find_conflict(action: StringName, new_keycode: int) -> StringName:
	for other: StringName in ACTION_ORDER:
		if other != action and int(current_bindings.get(other, 0)) == new_keycode:
			return other
	return &""


func rebind_action(action: StringName, new_keycode: int) -> StringName:
	var conflict := find_conflict(action, new_keycode)
	if conflict != &"":
		return conflict
	current_bindings[action] = new_keycode
	apply_to_input_map()
	bindings_changed.emit()
	return &""


func force_rebind_action(action: StringName, new_keycode: int) -> void:
	var conflict := find_conflict(action, new_keycode)
	if conflict != &"":
		# Swap keys cleanly so no duplicate remains
		current_bindings[conflict] = int(current_bindings.get(action, DEFAULT_KEYS[conflict]))
	current_bindings[action] = new_keycode
	apply_to_input_map()
	bindings_changed.emit()


func get_key_code(action: StringName) -> int:
	return int(current_bindings.get(action, DEFAULT_KEYS.get(action, KEY_NONE)))


func get_key_label(action: StringName) -> String:
	var code := get_key_code(action)
	if code == KEY_NONE:
		return "Sin asignar"
	if code == KEY_SPACE:
		return "ESPACIO"
	return OS.get_keycode_string(code as Key)


func get_action_display_name(action: StringName) -> String:
	return str(ACTION_LABELS.get(action, str(action)))


func to_dict() -> Dictionary:
	var out: Dictionary = {"_bindings_version": BINDINGS_SCHEMA_VERSION}
	for action: StringName in ACTION_ORDER:
		out[String(action)] = int(current_bindings.get(action, DEFAULT_KEYS[action]))
	return out


func from_dict(d: Dictionary) -> void:
	var schema := int(d.get("_bindings_version", 1))
	for action: StringName in ACTION_ORDER:
		var k := String(action)
		if d.has(k):
			var val := int(d[k])
			# Migrate legacy S-to-jump default cleanly to SPACE without clobbering other custom keys
			if schema < BINDINGS_SCHEMA_VERSION and action == &"jump" and val == KEY_S:
				val = KEY_SPACE
			current_bindings[action] = val
	apply_to_input_map()
	bindings_changed.emit()
