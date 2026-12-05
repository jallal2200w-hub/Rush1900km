class_name Speedometer
extends Control
## Premium digital instrument cluster for the driver's cockpit.

const MAX_KMH := 1900.0
const PANEL := Color(0.008, 0.016, 0.028, 0.97)
const PANEL_INNER := Color(0.018, 0.035, 0.052, 0.98)
const CYAN := Color(0.20, 0.88, 1.0)
const GOLD := Color(0.96, 0.69, 0.30)
const MUTED := Color(0.55, 0.68, 0.76)

var kmh := 0.0:
	set(value):
		if int(value) != int(kmh):
			queue_redraw()
		kmh = value
var reversing := false:
	set(value):
		if value != reversing:
			reversing = value
			queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(330.0, 174.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func angle_of(value: float) -> float:
	return TAU * clampf(value / MAX_KMH, 0.0, 1.0)


func _draw() -> void:
	var panel := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
	var frame := StyleBoxFlat.new()
	frame.bg_color = PANEL
	frame.border_color = Color(0.18, 0.62, 0.76, 0.95)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(13)
	draw_style_box(frame, panel)
	var inner := Rect2(Vector2(9.0, 9.0), size - Vector2(18.0, 18.0))
	var inset := StyleBoxFlat.new()
	inset.bg_color = PANEL_INNER
	inset.set_corner_radius_all(9)
	draw_style_box(inset, inner)

	var speed := clampf(kmh, 0.0, MAX_KMH)
	var value_color := Color(1.0, 0.28, 0.20) if speed > 1500.0 else CYAN
	# Header and live status.
	draw_string(UiStyle.BOLD, Vector2(18.0, 27.0), "DIGITAL INSTRUMENTS", HORIZONTAL_ALIGNMENT_LEFT, 220.0, 12, MUTED)
	draw_circle(Vector2(size.x - 56.0, 22.0), 3.5, Color(0.18, 0.95, 0.62))
	draw_string(UiStyle.BOLD, Vector2(size.x - 46.0, 27.0), "READY", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 10, Color(0.35, 0.9, 0.7))

	# Main digital speed readout.
	draw_string(UiStyle.BOLD, Vector2(18.0, 111.0), Persian.digits(int(roundf(speed))), HORIZONTAL_ALIGNMENT_LEFT, 205.0, 72, value_color)
	draw_string(UiStyle.BOLD, Vector2(218.0, 101.0), "km/h", HORIZONTAL_ALIGNMENT_LEFT, 70.0, 16, Color(0.78, 0.87, 0.93))
	draw_string(UiStyle.BOLD, Vector2(222.0, 62.0), "GEAR", HORIZONTAL_ALIGNMENT_LEFT, 48.0, 10, MUTED)
	draw_string(UiStyle.BOLD, Vector2(224.0, 91.0), "R" if reversing else "D", HORIZONTAL_ALIGNMENT_LEFT, 44.0, 25, GOLD)
	draw_string(UiStyle.BOLD, Vector2(222.0, 121.0), "LIMIT 1900", HORIZONTAL_ALIGNMENT_LEFT, 88.0, 10, MUTED)

	# High-resolution progress strip with graduated ticks.
	var bar := Rect2(Vector2(18.0, 139.0), Vector2(size.x - 36.0, 8.0))
	draw_rect(bar, Color(0.10, 0.17, 0.22), true)
	var fill := Rect2(bar.position, Vector2(bar.size.x * speed / MAX_KMH, bar.size.y))
	draw_rect(fill, value_color, true)
	for i in range(1, 10):
		var tick_x := bar.position.x + bar.size.x * float(i) / 10.0
		draw_line(Vector2(tick_x, 136.0), Vector2(tick_x, 150.0), Color(0.48, 0.61, 0.68, 0.65), 1.0)
	draw_string(UiStyle.BOLD, Vector2(18.0, 164.0), "0", HORIZONTAL_ALIGNMENT_LEFT, 20.0, 9, MUTED)
	draw_string(UiStyle.BOLD, Vector2(size.x - 52.0, 164.0), "1900", HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 9, GOLD)
