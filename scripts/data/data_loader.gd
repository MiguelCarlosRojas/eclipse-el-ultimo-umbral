class_name DataLoader
extends RefCounted

## Utility for loading and validating JSON data registries from res://data/.


static func load_json(res_path: String) -> Variant:
	if not FileAccess.file_exists(res_path):
		push_error("DataLoader: Missing JSON file: %s" % res_path)
		return {}
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		push_error("DataLoader: Failed to open JSON file: %s" % res_path)
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("DataLoader: Invalid JSON syntax in %s" % res_path)
		return {}
	return parsed


static func validate_unique_ids(items: Array, label: String) -> bool:
	var seen: Dictionary = {}
	for entry in items:
		var entry_id: String = ""
		if entry is Dictionary:
			entry_id = str(entry.get("id", ""))
		elif entry is Resource and "id" in entry:
			entry_id = str(entry.get("id"))
		if entry_id.is_empty():
			push_error("DataLoader: Empty ID found in %s" % label)
			return false
		if seen.has(entry_id):
			push_error("DataLoader: Duplicate ID '%s' found in %s" % [entry_id, label])
			return false
		seen[entry_id] = true
	return true
