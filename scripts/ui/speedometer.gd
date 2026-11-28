class_name Speedometer
extends Control
## Analogue speed gauge from 0 to 1900 km/h with a digital readout.

const START := PI * 0.75
const SWEEP := PI * 1.5
const MAX_KMH := 1900.0
const LABELS: Array[int] = [0, 200, 400, 600, 800, 1000, 1200, 1400, 1600, 1900]
const RADIUS := 134.0

var kmh := 0.0:
	set(value):
		if int(value) != int(kmh):
			queue_redraw()
		kmh = value
var reversing := false


func _ready() -> void:
	custom_minimum_size = Vector2(RADIUS * 2.0 + 8.0, RADIUS * 2.0 + 8.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Dial angle of a speed.
static func angle_of(value: float) -> float:
	return START + SWEEP * clampf(value / MAX_KMH, 0.0, 1.0)


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS, Color(0.012, 0.016, 0.028, 0.9))
	draw_arc(center, RADIUS - 2.0, 0.0, TAU, 96, Color(0.75, 0.78, 0.84), 4.0, true)
	draw_arc(center, RADIUS - 12.0, START, START + SWEEP, 96, Color(1, 1, 1, 0.14), 7.0, true)
	var color := UiStyle.ACCENT.lerp(Color(1.0, 0.2, 0.25), smoothstep(0.55, 0.9, kmh / MAX_KMH))
	if kmh > 2.0:
		draw_arc(center, RADIUS - 12.0, START, angle_of(kmh), 96, color, 7.0, true)
	for value in range(0, 1901, 50):
		var direction := Vector2.from_angle(angle_of(value))
		var big := value % 200 == 0 or value == 1900
		var tint := Color(1.0, 0.35, 0.3) if value >= 1600 else Color(1, 1, 1, 0.9 if big else 0.5)
		draw_line(center + direction * (RADIUS - (30.0 if big else 23.0)), center + direction * (RADIUS - 17.0),
			tint, 3.0 if big else 1.5, true)
	for value in LABELS:
		var at := center + Vector2.from_angle(angle_of(value)) * (RADIUS - 46.0)
		draw_string(UiStyle.BOLD, at + Vector2(-30.0, 5.0), Persian.digits(value),
			HORIZONTAL_ALIGNMENT_CENTER, 60.0, 15, Color(1, 1, 1, 0.95))
	var needle := Vector2.from_angle(angle_of(kmh))
	draw_line(center - needle * 16.0, center + needle * (RADIUS - 20.0), Color(1.0, 0.45, 0.1), 5.0, true)
	draw_circle(center, 9.0, Color(0.8, 0.82, 0.86))
	draw_string(UiStyle.BOLD, Vector2(0, center.y + 58.0), Persian.digits(int(roundf(kmh))),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 46, Color.WHITE)
	var unit := "دنده عقب" if reversing else "کیلومتر/ساعت"
	draw_string(UiStyle.BOLD, Vector2(0, center.y + 84.0), unit,
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.65, 0.82, 1.0))
