class_name AttackData
extends Resource

## Modular attack profile driving melee sweeps, air attacks, heavy shield-breakers,
## multi-projectile volleys, status effects, and special abilities.

@export var id: String = "attack_basic"
@export var display_name: String = "Golpe"
@export var pattern: String = "MELEE_ARC" # MELEE_ARC | MELEE_SLAM | MELEE_WHIP | MELEE_DASH | RANGED_PROJ | MAGIC_HOMING
@export var damage_mult: float = 1.0
@export var cooldown: float = 0.28
@export var range_px: float = 68.0
@export var hitbox_size: Vector2 = Vector2(64.0, 52.0)
@export var knockback: float = 150.0
@export var stun_duration: float = 0.0
@export var projectile_count: int = 1
@export var projectile_speed: float = 0.0
@export var spread_deg: float = 0.0
@export var dash_speed: float = 0.0
@export var status_effect: String = "" # "" | "chill" | "shock" | "burn" | "siphon" | "armor_break"
@export var lifesteal: int = 0
@export var breaks_shield: bool = false
@export var tint: Color = Color("#F2E9D8")
@export var sfx_path: String = "res://assets/audio/sound_effects/attack.wav"


static func from_dict(d: Dictionary, default_tint: Color = Color.WHITE) -> AttackData:
	var a := AttackData.new()
	a.id = str(d.get("id", "atk"))
	a.display_name = str(d.get("display_name", "Ataque"))
	a.pattern = str(d.get("pattern", "MELEE_ARC"))
	a.damage_mult = float(d.get("damage_mult", 1.0))
	a.cooldown = float(d.get("cooldown", 0.28))
	a.range_px = float(d.get("range_px", 68.0))
	var hs: Array = d.get("hitbox_size", [64.0, 52.0])
	if hs is Array and hs.size() >= 2:
		a.hitbox_size = Vector2(float(hs[0]), float(hs[1]))
	a.knockback = float(d.get("knockback", 150.0))
	a.stun_duration = float(d.get("stun_duration", 0.0))
	a.projectile_count = int(d.get("projectile_count", 1))
	a.projectile_speed = float(d.get("projectile_speed", 0.0))
	a.spread_deg = float(d.get("spread_deg", 0.0))
	a.dash_speed = float(d.get("dash_speed", 0.0))
	a.status_effect = str(d.get("status_effect", ""))
	a.lifesteal = int(d.get("lifesteal", 0))
	a.breaks_shield = bool(d.get("breaks_shield", false))
	var t_hex := str(d.get("tint", ""))
	a.tint = Color.html(t_hex) if not t_hex.is_empty() else default_tint
	a.sfx_path = str(d.get("sfx_path", "res://assets/audio/sound_effects/attack.wav"))
	return a
