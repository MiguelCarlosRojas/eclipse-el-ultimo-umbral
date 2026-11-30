extends Node

## Event-driven priority notification queue with deduplication cooldowns
## and multi-category sound/visual alerts.

signal notification_requested(payload: Dictionary)
signal clear_requested

enum Category {
	ACHIEVEMENT,
	ITEM,
	OUTFIT,
	SKILL,
	HEALTH,
	LEVEL_MAP,
	NARRATIVE,
	SECRET,
}

const CATEGORY_META: Dictionary = {
	Category.ACHIEVEMENT: {"header": "LOGRO DESBLOQUEADO", "color": Color(1.0, 0.75, 0.16), "sound": "res://assets/audio/notifications/achievement.wav"},
	Category.ITEM: {"header": "OBJETO OBTENIDO", "color": Color(0.28, 0.63, 1.0), "sound": "res://assets/audio/notifications/notify_chime.wav"},
	Category.OUTFIT: {"header": "VESTIMENTA EQUIPADA", "color": Color(0.78, 0.47, 1.0), "sound": "res://assets/audio/notifications/notify_chime.wav"},
	Category.SKILL: {"header": "HABILIDAD Y PROGRESO", "color": Color(0.24, 0.90, 0.55), "sound": "res://assets/audio/notifications/notify_chime.wav"},
	Category.HEALTH: {"header": "SALUD Y SUPERVIVENCIA", "color": Color(1.0, 0.31, 0.31), "sound": "res://assets/audio/notifications/alarm_critical.wav"},
	Category.LEVEL_MAP: {"header": "MAPA Y NIVELES", "color": Color(1.0, 0.55, 0.16), "sound": "res://assets/audio/notifications/notify_chime.wav"},
	Category.NARRATIVE: {"header": "HISTORIA Y EQUIPO", "color": Color(0.86, 0.86, 0.98), "sound": "res://assets/audio/notifications/notify_chime.wav"},
	Category.SECRET: {"header": "SECRETO DESCUBIERTO", "color": Color(0.95, 0.30, 0.52), "sound": "res://assets/audio/sound_effects/secret_unlock.wav"},
}

var _recent_keys: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func post(title: String, message: String, category: Category = Category.NARRATIVE, priority: bool = false, dedupe_key: String = "", cooldown_ms: int = 3500) -> void:
	var key := dedupe_key if not dedupe_key.is_empty() else "%d:%s:%s" % [int(category), title, message]
	var now := Time.get_ticks_msec()
	if _recent_keys.has(key) and (now - int(_recent_keys[key])) < cooldown_ms:
		return
	_recent_keys[key] = now

	var meta: Dictionary = CATEGORY_META.get(category, CATEGORY_META[Category.NARRATIVE])
	var payload := {
		"title": title,
		"message": message,
		"header": meta["header"],
		"color": meta["color"],
		"category": int(category),
		"priority": priority,
		"duration": 3.8 if priority else 3.2,
	}
	AudioManager.play_notification(str(meta["sound"]))
	notification_requested.emit(payload)


func clear_all() -> void:
	_recent_keys.clear()
	clear_requested.emit()
