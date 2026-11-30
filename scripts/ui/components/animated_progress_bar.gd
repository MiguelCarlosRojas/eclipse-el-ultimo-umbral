class_name AnimatedProgressBar
extends Control

## Ornamental ECLIPSE Health / Progress Bar featuring:
## - Beveled obsidian/gold Gothic frame
## - Smooth trailing damage ghost fill
## - Luminous healing flash
## - Critical low-health crimson pulse (ratio <= 0.25)

@export var accent_color: Color = Color("#9C2233")
@export var critical_pulse_enabled: bool = true

var max_value: float = 100.0
var value: float = 100.0
var _ghost_ratio: float = 1.0
var _display_ratio: float = 1.0
var _heal_flash: float = 0.0
var _pulse_phase: float = 0.0
var _tw: Tween = null


func _ready() -> void:
	custom_minimum_size = Vector2(220, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(new_val: float, new_max: float, instant: bool = false) -> void:
	var prev := value
	max_value = maxf(1.0, new_max)
	value = clampf(new_val, 0.0, max_value)
	var target_ratio := value / max_value
	if instant or UIAnimator.is_reduced_motion():
		_display_ratio = target_ratio
		_ghost_ratio = target_ratio
		queue_redraw()
		return
	if value > prev + 0.5:
		_heal_flash = 1.0
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw.set_parallel(true)
	_tw.tween_property(self, "_display_ratio", target_ratio, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "_ghost_ratio", target_ratio, 0.55).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	var dirty := false
	if _heal_flash > 0.0:
		_heal_flash = maxf(0.0, _heal_flash - delta * 2.6)
		dirty = true
	if critical_pulse_enabled and _display_ratio <= 0.26 and _display_ratio > 0.0 and not UIAnimator.is_reduced_motion():
		_pulse_phase += delta * 7.5
		dirty = true
	elif absf(_ghost_ratio - _display_ratio) > 0.002:
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 4.0 or h <= 4.0:
		return

	# Outer ornamental dark obsidian plate + aged-gold rim
	draw_rect(Rect2(0, 0, w, h), Color(0.043, 0.047, 0.071, 0.96))
	draw_rect(Rect2(2, 2, w - 4, h - 4), Color(0.09, 0.08, 0.11, 0.96))

	var inner := Rect2(4, 4, w - 8, h - 8)
	# Trailing damage ghost bar (bright amber-crimson fade)
	if _ghost_ratio > _display_ratio:
		draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x * clampf(_ghost_ratio, 0.0, 1.0), inner.size.y), Color(0.95, 0.65, 0.24, 0.72))

	# Main proportional fill with critical pulse or heal shimmer
	var fill_col := accent_color
	if critical_pulse_enabled and _display_ratio <= 0.26:
		var pulse := 0.5 + 0.5 * sin(_pulse_phase)
		fill_col = fill_col.lerp(Color(1.0, 0.22, 0.30), pulse * 0.75)
	if _heal_flash > 0.0:
		fill_col = fill_col.lerp(Color(0.92, 1.0, 0.85), _heal_flash * 0.75)

	var fw := inner.size.x * clampf(_display_ratio, 0.0, 1.0)
	if fw > 0.5:
		draw_rect(Rect2(inner.position.x, inner.position.y, fw, inner.size.y), fill_col)
		# Crisp upper specular highlight bevel inside bar
		draw_rect(Rect2(inner.position.x, inner.position.y, fw, maxf(2.0, inner.size.y * 0.24)), fill_col.lightened(0.28))

	# Subtle 25% gothic notch dividers
	for notch: float in [0.25, 0.50, 0.75]:
		var nx: float = inner.position.x + inner.size.x * notch
		draw_line(Vector2(nx, inner.position.y), Vector2(nx, inner.position.y + inner.size.y), Color(0.04, 0.04, 0.07, 0.45), 1.0)

	# Aged gold outer & inner filigree border + corner rivets
	var rim := Color(0.79, 0.61, 0.26, 0.95)
	if critical_pulse_enabled and _display_ratio <= 0.26:
		rim = rim.lerp(Color(0.96, 0.25, 0.34), 0.5 + 0.5 * sin(_pulse_phase))
	draw_rect(Rect2(0, 0, w, h), rim, false, 2.0)
	draw_rect(Rect2(3, 3, w - 6, h - 6), Color(0.25, 0.14, 0.18, 0.85), false, 1.0)
	for corner in [Vector2(2, 2), Vector2(w - 4, 2), Vector2(2, h - 4), Vector2(w - 4, h - 4)]:
		draw_rect(Rect2(corner, Vector2(2, 2)), UIAnimator.COL_IVORY)
