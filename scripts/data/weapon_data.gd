class_name WeaponData
extends Resource

## Data-driven Weapon Resource uniting visual identity, world origin,
## combo scaling, and primary / secondary / air / special AttackData configs.

@export var weapon_id: String = "unarmed"
@export var name: String = "Combate Desarmado"
@export var description: String = "Puñetazos rápidos, patadas y onda interior."
@export var world_origin: String = "prologue"
@export var world_label: String = "Estilo Base"
@export var weapon_type: String = "UNARMED"
@export var damage: int = 10
@export var attack_speed: float = 1.0
@export var attack_range: float = 64.0
@export var attack_cooldown: float = 0.24
@export var combo_multipliers: Array[float] = [1.0, 1.18, 1.48]
@export var primary_attack: AttackData
@export var secondary_attack: AttackData
@export var air_attack: AttackData
@export var special_attack: AttackData
@export var animation_set: String = "unarmed"
@export var visual_effect: String = "fist_arc"
@export var sound_effects: Dictionary = {}
@export var unlock_condition: String = "Disponible sin armas"
@export var rarity: String = "COMMON"
@export var icon: String = "res://assets/images/ui/unarmed_fist.png"
@export var tint: Color = Color("#F2E9D8")


static func from_dict(d: Dictionary) -> WeaponData:
	var w := WeaponData.new()
	w.weapon_id = str(d.get("weapon_id", "unarmed"))
	w.name = str(d.get("name", "Arma"))
	w.description = str(d.get("description", ""))
	w.world_origin = str(d.get("world_origin", "map_1"))
	w.world_label = str(d.get("world_label", ""))
	w.weapon_type = str(d.get("weapon_type", "MELEE_FAST"))
	w.damage = int(d.get("damage", 15))
	w.attack_speed = float(d.get("attack_speed", 1.0))
	w.attack_range = float(d.get("attack_range", 72.0))
	w.attack_cooldown = float(d.get("attack_cooldown", 0.28))
	w.combo_multipliers.clear()
	for m in d.get("combo_configuration", [1.0, 1.15, 1.4]):
		w.combo_multipliers.append(float(m))
	if w.combo_multipliers.is_empty():
		w.combo_multipliers.append(1.0)
	w.tint = Color.html(str(d.get("tint", "#C99C42")))
	w.animation_set = str(d.get("animation_set", "armed"))
	w.visual_effect = str(d.get("visual_effect", "slash"))
	w.sound_effects = d.get("sound_effects", {})
	w.unlock_condition = str(d.get("unlock_condition", ""))
	w.rarity = str(d.get("rarity", "COMMON"))
	w.icon = str(d.get("icon", "res://assets/images/ui/unarmed_fist.png"))
	w.primary_attack = AttackData.from_dict(d.get("primary_attack", {}), w.tint)
	w.secondary_attack = AttackData.from_dict(d.get("secondary_attack", {}), w.tint.lightened(0.2))
	w.air_attack = AttackData.from_dict(d.get("air_attack", {}), w.tint)
	w.special_attack = AttackData.from_dict(d.get("special_attack", {}), w.tint.lightened(0.35))
	return w
