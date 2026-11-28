class_name Speedometer
extends Control
## Neon speed gauge.

const START := PI * 0.8
const SWEEP := PI * 1.4
const MAX_KMH := 320.0

var kmh := 0.0:
	set(value):
		if int(value) != int(kmh):
			queue_redraw()
		kmh = value
var reversing := false


func _ready() -> void:
	custom_minimum_size = Vector2(230, 190)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 108.0)
	draw_circle(center, 104.0, Color(0.015, 0.03, 0.07, 0.66))
	draw_arc(center, 94.0, START, START + SWEEP, 64, Color(1, 1, 1, 0.14), 10.0, true)
	var ratio := clampf(kmh / MAX_KMH, 0.0, 1.0)
	if ratio > 0.002:
		var color := UiStyle.ACCENT.lerp(Color(1.0, 0.2, 0.25), smoothstep(0.65, 0.95, ratio))
		draw_arc(center, 94.0, START, START + SWEEP * ratio, 64, color, 10.0, true)
	for i in 17:
		var direction := Vector2.from_angle(START + SWEEP * i / 16.0)
		draw_line(center + direction * 74.0, center + direction * (83.0 if i % 2 == 0 else 79.0), Color(1, 1, 1, 0.55), 2.0, true)
	draw_string(UiStyle.BOLD, Vector2(0, center.y + 14.0), Persian.digits(int(kmh)),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 54, Color.WHITE)
	var unit := "دنده عقب" if reversing else "کیلومتر/ساعت"
	draw_string(UiStyle.BOLD, Vector2(0, center.y + 48.0), unit,
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.65, 0.82, 1.0))
