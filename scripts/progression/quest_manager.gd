extends Node

## Manages campaign storyline & exploration quests loaded from data/quests/quests.json.

signal quests_changed

var quests: Array[Dictionary] = []
var completed_quests: Dictionary = {}


func _ready() -> void:
	_load_quests()
	reset_all()


func _load_quests() -> void:
	quests.clear()
	var q_json: Variant = DataLoader.load_json("res://data/quests/quests.json")
	if q_json is Dictionary:
		for q in q_json.get("quests", []):
			if q is Dictionary:
				quests.append(q)


func reset_all() -> void:
	completed_quests.clear()
	quests_changed.emit()


func sync_with_progression() -> void:
	var changed := false
	for q in quests:
		var qid := str(q.get("id", ""))
		if bool(completed_quests.get(qid, false)):
			continue
		var req_boss := str(q.get("required_boss", ""))
		if not req_boss.is_empty() and bool(ProgressionManager.defeated_bosses.get(req_boss, false)):
			completed_quests[qid] = true
			changed = true
	if changed:
		quests_changed.emit()


func get_active_quest() -> Dictionary:
	for q in quests:
		var qid := str(q.get("id", ""))
		if not bool(completed_quests.get(qid, false)):
			return q
	return {}


func to_dict() -> Dictionary:
	return {"completed": completed_quests.duplicate()}


func from_dict(d: Dictionary) -> void:
	completed_quests.clear()
	if d.has("completed") and d["completed"] is Dictionary:
		for k in d["completed"].keys():
			completed_quests[str(k)] = bool(d["completed"][k])
	quests_changed.emit()
