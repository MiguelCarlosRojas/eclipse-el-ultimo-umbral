class_name CombatStyleRegistry
extends RefCounted

## Central registry for all 10 playable Combat Styles (no character prefixes).
## Handles JSON loading, legacy ID migration, weapon compatibility checks
## (without ever gifting unowned weapons), and gameplay stat modifiers.

const STYLES_PATH := "res://data/styles/combat_styles.json"

const LEGACY_STYLE_ALIASES := {
	"el_primo": "threshold_guardian",
	"el_jony": "shadow_hunter",
	"carlitos": "wandering_explorer",
}

static var _cache_loaded: bool = false
static var _styles_order: Array[Dictionary] = []
static var _styles_by_id: Dictionary = {}


static func ensure_loaded() -> void:
	if _cache_loaded and not _styles_order.is_empty():
		return
	_styles_order.clear()
	_styles_by_id.clear()
	var raw: Variant = DataLoader.load_json(STYLES_PATH)
	if raw is Dictionary:
		for entry in raw.get("styles", []):
			if entry is Dictionary:
				var sid := str(entry.get("id", ""))
				if not sid.is_empty():
					_styles_order.append(entry)
					_styles_by_id[sid] = entry
	_cache_loaded = true


static func normalize_style_id(style_id: String) -> String:
	ensure_loaded()
	if LEGACY_STYLE_ALIASES.has(style_id):
		return str(LEGACY_STYLE_ALIASES[style_id])
	if _styles_by_id.has(style_id):
		return style_id
	return "duelist"


static func get_all_styles() -> Array[Dictionary]:
	ensure_loaded()
	return _styles_order


static func get_style(style_id: String) -> Dictionary:
	ensure_loaded()
	var norm := normalize_style_id(style_id)
	return _styles_by_id.get(norm, _styles_order[0] if not _styles_order.is_empty() else {})


static func is_weapon_compatible(weapon_id: String, style_id: String) -> bool:
	if weapon_id.is_empty() or weapon_id == "unarmed":
		return true
	var st := get_style(style_id)
	var compat: Array = st.get("compatible_weapons", [])
	return weapon_id in compat
