class_name CockpitView
extends Control
## Driver-seat overlay: windshield, stitched dashboard, centre display and steering wheel.

const BODY := Color(0.035, 0.038, 0.046)
const LEATHER := Color(0.075, 0.062, 0.055)
const STITCH := Color(0.80, 0.55, 0.28, 0.8)
const SCREEN := Color(0.015, 0.075, 0.095)

var steering := 0.0:
	set(value):
		if absf(value - steering) > 0.004:
			steering = value
			queue_redraw()
var braking := false:
	set(value):
		if value != braking:
			braking = value
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 100.0 or h < 100.0:
		return
	_shape([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.05), Vector2(w * 0.7, h * 0.018),
		Vector2(w * 0.3, h * 0.018), Vector2(0, h * 0.05)], BODY)
	for side: float in [0.0, 1.0]:
		var sign_x := 1.0 - 2.0 * side
		var edge := w * side
		_shape([Vector2(edge, 0), Vector2(edge + sign_x * w * 0.085, 0),
			Vector2(edge + sign_x * w * 0.018, h * 0.66), Vector2(edge, h * 0.72)], BODY)
	var dash := [Vector2(0, h * 0.69), Vector2(w * 0.17, h * 0.645), Vector2(w * 0.36, h * 0.655),
		Vector2(w * 0.5, h * 0.625), Vector2(w * 0.64, h * 0.655), Vector2(w * 0.83, h * 0.645),
		Vector2(w, h * 0.69), Vector2(w, h), Vector2(0, h)]
	_shape(dash, LEATHER)
	var ridge := PackedVector2Array(dash.slice(0, 7))
	draw_polyline(ridge, Color(0.22, 0.18, 0.15), 5.0, true)
	draw_polyline(Transform2D(0.0, Vector2(0.0, 13.0)) * ridge, STITCH, 1.5, true)
	# Brushed-metal air vents and the centre infotainment display.
	for x: float in [0.31, 0.69]:
		for i in 4:
			draw_rect(Rect2(w * x - 38.0, h * 0.70 + i * 9.0, 76.0, 4.0), Color(0.015, 0.015, 0.018))
	var screen := Rect2(w * 0.72, h * 0.72, w * 0.19, h * 0.105)
	draw_rect(screen.grow(5.0), Color(0.16, 0.17, 0.18), true)
	draw_rect(screen, SCREEN, true)
	draw_rect(screen, Color(0.20, 0.65, 0.72), false, 1.5)
	draw_line(screen.position + Vector2(8.0, screen.size.y * 0.68), screen.position + Vector2(screen.size.x - 8.0, screen.size.y * 0.68), Color(0.12, 0.52, 0.6), 1.5)
	draw_polyline(PackedVector2Array([
		screen.position + Vector2(8.0, screen.size.y * 0.52),
		screen.position + Vector2(screen.size.x * 0.35, screen.size.y * 0.36),
		screen.position + Vector2(screen.size.x * 0.58, screen.size.y * 0.56),
		screen.position + Vector2(screen.size.x - 8.0, screen.size.y * 0.22)
	]), Color(0.25, 0.9, 0.8), 2.0, true)
	if braking:
		draw_circle(Vector2(w * 0.66, h * 0.755), 9.0, Color(1.0, 0.16, 0.1))
	# Steering wheel, drawn over the dashboard.
	var hub := Vector2(w * 0.5, h - 40.0)
	var radius := minf(h * 0.33, w * 0.19)
	var turn := steering * 1.5
	for angle: float in [PI * 0.04, PI * 0.96, PI * 0.5]:
		draw_line(hub, hub + Vector2.from_angle(angle + turn) * radius, Color(0.12, 0.12, 0.14), 24.0, true)
	draw_arc(hub, radius, 0.0, TAU, 96, Color(0.025, 0.025, 0.03), 34.0, true)
	draw_arc(hub, radius - 13.0, 0.0, TAU, 96, Color(0.28, 0.29, 0.32), 2.0, true)
	draw_arc(hub, radius + 4.0, -PI * 0.5 - 0.07 + turn, -PI * 0.5 + 0.07 + turn, 8, Color(0.9, 0.16, 0.1), 24.0, true)
	# Rear-view mirror and its blue-tinted reflective surface.
	draw_line(Vector2(w * 0.80, 0.0), Vector2(w * 0.80, h * 0.19), BODY, 6.0)
	var mirror := Rect2(w * 0.80 - 72.0, h * 0.185, 144.0, 42.0)
	draw_rect(mirror, BODY)
	draw_rect(mirror.grow(-5.0), Color(0.35, 0.45, 0.58, 0.85))


func _shape(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)
