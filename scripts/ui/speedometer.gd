class_name Speedometer
extends Control
## Premium digital instrument cluster, scaled for the cockpit view.

const MAX_KMH := 1900.0
const PANEL := Color(0.008, 0.016, 0.028, 0.94)
const CYAN := Color(0.20, 0.88, 1.0)
const GOLD := Color(0.92, 0.66, 0.28)

var kmh := 0.0:
	set(value):
		if int(value) != int(kmh):
			queue_redraw()
		kmh = value
var reversing := false


func _ready() -> void:
	custom_minimum_size = Vector2(286.0, 154.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func angle_of(value: float) -> float:
	return TAU * clampf(value / MAX_KMH, 0.0, 1.0)


func _draw() -> void:
	var panel := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
	draw_rect(panel, PANEL, true)
	draw_rect(panel, Color(0.18, 0.48, 0.58, 0.9), false, 2.0)
	var speed := clampf(kmh, 0.0, MAX_KMH)
	var value_color := Color(1.0, 0.28, 0.20) if speed > 1500.0 else CYAN
	draw_string(UiStyle.BOLD, Vector2(18.0, 31.0), "DIGITAL SPEED", HORIZONTAL_ALIGNMENT_LEFT, 170.0, 14, Color(0.66, 0.77, 0.84))
	draw_string(UiStyle.BOLD, Vector2(14.0, 105.0), Persian.digits(int(roundf(speed))), HORIZONTAL_ALIGNMENT_LEFT, 190.0, 76, value_color)
	draw_string(UiStyle.BOLD, Vector2(196.0, 96.0), "km/h", HORIZONTAL_ALIGNMENT_LEFT, 78.0, 16, Color(0.74, 0.83, 0.9))
	draw_string(UiStyle.BOLD, Vector2(204.0, 57.0), "D" if not reversing else "R", HORIZONTAL_ALIGNMENT_LEFT, 48.0, 27, GOLD)
	draw_string(UiStyle.BOLD, Vector2(204.0, 119.0), "MAX 1900", HORIZONTAL_ALIGNMENT_LEFT, 78.0, 11, Color(0.58, 0.66, 0.72))
	var bar := Rect2(Vector2(16.0, 129.0), Vector2(size.x - 32.0, 8.0))
	draw_rect(bar, Color(0.12, 0.18, 0.23), true)
	var fill := Rect2(bar.position, Vector2(bar.size.x * speed / MAX_KMH, bar.size.y))
	draw_rect(fill, value_color, true)
	for i in 1: # subtle end marker, kept separate for crisp digital styling
		draw_line(Vector2(bar.end.x, bar.position.y - 3.0), Vector2(bar.end.x, bar.end.y + 3.0), GOLD, 1.5)
