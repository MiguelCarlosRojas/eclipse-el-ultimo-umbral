extends Node

## Centralized Progressive Unlock Registry ("Sistema Centralizado de Desbloqueos").
## Ensures Inventory, Weapons, Skill Tree, Achievements, Maps, and Endings Gallery
## stay hidden/locked until genuinely discovered in the active campaign,
## and syncs cleanly with SaveManager persistence and legacy save migration.

signal unlocks_changed
signal system_unlocked(system_id: String, title: String, explanation: String)
signal weapon_discovered(item: DataModels.ItemData)

const SYSTEMS := ["inventory", "weapons", "skills", "achievements", "endings_gallery", "maps"]

var states: Dictionary = {}
var discovered_weapons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_all()


func reset_all() -> void:
	states.clear()
	for s: String in SYSTEMS:
		states[s] = false
	discovered_weapons.clear()
	unlocks_changed.emit()


func is_unlocked(system_id: String) -> bool:
	return bool(states.get(system_id, false))


func unlock_system(system_id: String, title: String = "", explanation: String = "", silent: bool = false) -> bool:
	if is_unlocked(system_id):
		return false
	states[system_id] = true
	if not silent and not title.is_empty():
		NotificationManager.post(title, explanation, NotificationManager.Category.SKILL, true, "unlock_" + system_id, 1000)
		system_unlocked.emit(system_id, title, explanation)
	unlocks_changed.emit()
	return true


func discover_weapon(item: DataModels.ItemData, silent: bool = false) -> void:
	if item == null:
		return
	var is_new_weapon := not bool(discovered_weapons.get(item.id, false))
	discovered_weapons[item.id] = true
	var first_ever_weapon := not is_unlocked("weapons")
	states["weapons"] = true
	if not is_unlocked("inventory"):
		states["inventory"] = true
	if not silent:
		if first_ever_weapon:
			unlocks_changed.emit()
			NotificationManager.post(
				"¡Primera Arma Descubierta!",
				"Obtuviste «%s». El apartado de Armas ha sido desbloqueado en tu menú e inventario." % item.name,
				NotificationManager.Category.ITEM,
				true,
				"first_weapon",
				1000
			)
			system_unlocked.emit("weapons", "¡Armas Desbloqueadas!", "Obtuviste tu primera arma: %s. Puedes equiparla e inspeccionar sus atributos." % item.name)
		elif is_new_weapon:
			NotificationManager.post("Arma registrada", "%s añadida al arsenal." % item.name, NotificationManager.Category.ITEM)
		weapon_discovered.emit(item)
	unlocks_changed.emit()


func is_weapon_discovered(item_id: String) -> bool:
	return bool(discovered_weapons.get(item_id, false))


func sync_from_progression_state() -> void:
	# Reconstruct unlocks cleanly for pre-UnlockManager / imported Java saves
	if ProgressionManager.inventory_counts.size() > 0:
		states["inventory"] = true
	for item_id: String in ProgressionManager.inventory_counts.keys():
		var it: DataModels.ItemData = ProgressionManager.items_by_id.get(item_id, null)
		if it != null and it.type == "WEAPON":
			states["weapons"] = true
			discovered_weapons[item_id] = true
	if ProgressionManager.available_skill_points > 0 or ProgressionManager.total_skill_points_earned > 0 or ProgressionManager.unlocked_skills.size() > 0:
		states["skills"] = true
	if ProgressionManager.get_unlocked_achievements_count() > 0:
		states["achievements"] = true
	if NarrativeManager.unlocked_endings.size() > 0:
		states["endings_gallery"] = true
	if ProgressionManager.get_completed_main_level_count() > 0 or ProgressionManager.get_completed_secret_level_count() > 0:
		states["maps"] = true
	unlocks_changed.emit()


func to_dict() -> Dictionary:
	return {
		"states": states.duplicate(),
		"discovered_weapons": discovered_weapons.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	reset_all()
	if d.has("states") and d["states"] is Dictionary:
		for k in d["states"].keys():
			states[str(k)] = bool(d["states"][k])
	if d.has("discovered_weapons") and d["discovered_weapons"] is Dictionary:
		for k in d["discovered_weapons"].keys():
			discovered_weapons[str(k)] = bool(d["discovered_weapons"][k])
	# Endings gallery strictly requires >= 1 confirmed ending
	if NarrativeManager.unlocked_endings.is_empty():
		states["endings_gallery"] = false
	unlocks_changed.emit()
