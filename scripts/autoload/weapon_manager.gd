extends Node

## Modular Registry of Unarmed & 15-World Signature Weapons (data/weapons/weapons.json).
## Acts as the single data source linking WeaponData, AttackData, world origins,
## and PlayerCombatController behaviors cleanly without hardcoded player.gd branches.

const WEAPONS_PATH := "res://data/weapons/weapons.json"

var weapons_by_id: Dictionary = {}
var world_signature_weapons: Dictionary = {} # map_id -> Array[String] weapon_ids
var unarmed_profile: WeaponData


func _ready() -> void:
	_load_weapons()


func _load_weapons() -> void:
	weapons_by_id.clear()
	world_signature_weapons.clear()
	var raw: Variant = DataLoader.load_json(WEAPONS_PATH)
	if raw is Dictionary:
		for entry in raw.get("weapons", []):
			if entry is Dictionary:
				var wd := WeaponData.from_dict(entry)
				weapons_by_id[wd.weapon_id] = wd
				if wd.weapon_id == "unarmed":
					unarmed_profile = wd
				elif not wd.world_origin.is_empty():
					if not world_signature_weapons.has(wd.world_origin):
						world_signature_weapons[wd.world_origin] = []
					world_signature_weapons[wd.world_origin].append(wd.weapon_id)
	if unarmed_profile == null:
		unarmed_profile = WeaponData.new()
		unarmed_profile.primary_attack = AttackData.new()
		unarmed_profile.secondary_attack = AttackData.new()
		unarmed_profile.air_attack = AttackData.new()
		unarmed_profile.special_attack = AttackData.new()


func get_active_weapon_profile() -> WeaponData:
	var eq_id := ProgressionManager.equipped_weapon_id
	if eq_id.is_empty() or not ProgressionManager.has_item(eq_id):
		return unarmed_profile
	var wd: WeaponData = weapons_by_id.get(eq_id, null)
	return wd if wd != null else unarmed_profile


func get_weapon(weapon_id: String) -> WeaponData:
	return weapons_by_id.get(weapon_id, null)


func get_world_weapon_id(map_id: String) -> String:
	var arr: Array = world_signature_weapons.get(map_id, [])
	if arr.is_empty():
		return ""
	# Prefer non-starter signature weapon when a map has 2 (e.g. map_1 has starter dagger + oak bow)
	return str(arr[arr.size() - 1])
