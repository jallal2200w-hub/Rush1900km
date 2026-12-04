class_name CockpitView
extends Control
## Detailed driver-seat cockpit overlay: windshield frame, stitched dashboard,
## centre display, air vents, controls, steering wheel and driver hands.

const BODY := Color(0.025, 0.029, 0.037)
const LEATHER := Color(0.075, 0.062, 0.055)
const LEATHER_HIGHLIGHT := Color(0.14, 0.12, 0.105)
const STITCH := Color(0.82, 0.59, 0.31, 0.9)
const SCREEN := Color(0.012, 0.075, 0.092)
const METAL := Color(0.34, 0.38, 0.42)
const HAND := Color(0.68, 0.43, 0.31)
const HAND_LIGHT := Color(0.82, 0.58, 0.43)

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

	# Windscreen pillars and upper roof edge.
	_shape([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.035),
		Vector2(w * 0.68, h * 0.018), Vector2(w * 0.32, h * 0.018),
		Vector2(0, h * 0.035)], BODY)
	for side: float in [0.0, 1.0]:
		var sign_x := 1.0 - 2.0 * side
		var edge := w * side
		_shape([Vector2(edge, 0), Vector2(edge + sign_x * w * 0.09, 0),
			Vector2(edge + sign_x * w * 0.025, h * 0.68), Vector2(edge, h * 0.73)], BODY)
		draw_line(Vector2(edge + sign_x * 5.0, h * 0.08),
			Vector2(edge + sign_x * w * 0.018, h * 0.63), Color(0.18, 0.19, 0.21), 3.0)

	# Soft lower dashboard silhouette with leather top and stitched edge.
	var dash := PackedVector2Array([
		Vector2(0, h * 0.69), Vector2(w * 0.17, h * 0.645),
		Vector2(w * 0.36, h * 0.655), Vector2(w * 0.5, h * 0.625),
		Vector2(w * 0.64, h * 0.655), Vector2(w * 0.83, h * 0.645),
		Vector2(w, h * 0.69), Vector2(w, h), Vector2(0, h)])
	_shape(dash, LEATHER)
	var ridge := PackedVector2Array(dash.slice(0, 7))
	draw_polyline(ridge, LEATHER_HIGHLIGHT, 7.0, true)
	draw_polyline(Transform2D(0.0, Vector2(0.0, 13.0)) * ridge, STITCH, 1.5, true)

	# Driver-side instrument hood and metallic trim.
	var cluster := Rect2(w * 0.12, h * 0.70, w * 0.23, h * 0.12)
	draw_rect(cluster.grow(8.0), BODY, true, 12.0)
	draw_rect(cluster, Color(0.012, 0.018, 0.025), true, 8.0)
	draw_arc(Vector2(cluster.position.x + cluster.size.x * 0.5, cluster.position.y + cluster.size.y * 0.92),
		cluster.size.x * 0.34, PI, TAU, 40, Color(0.12, 0.66, 0.78), 2.0, true)
	draw_line(cluster.position + Vector2(12, cluster.size.y * 0.78),
		cluster.position + Vector2(cluster.size.x - 12, cluster.size.y * 0.78), METAL, 1.0)

	# Brushed-metal air vents and individual slats.
	for x: float in [0.39, 0.62]:
		var vent := Rect2(w * x - 42.0, h * 0.70, 84.0, 28.0)
		draw_rect(vent.grow(4.0), Color(0.035, 0.038, 0.043), true, 5.0)
		draw_rect(vent, METAL, false, 1.5)
		for i in 4:
			draw_line(Vector2(vent.position.x + 7.0, vent.position.y + 6.0 + i * 5.0),
				Vector2(vent.end.x - 7.0, vent.position.y + 6.0 + i * 5.0),
				Color(0.20, 0.23, 0.26), 1.5)

	# Centre infotainment display with a simple navigation trace.
	var screen := Rect2(w * 0.72, h * 0.715, w * 0.19, h * 0.115)
	draw_rect(screen.grow(6.0), Color(0.19, 0.20, 0.21), true, 7.0)
	draw_rect(screen, SCREEN, true, 4.0)
	draw_rect(screen, Color(0.20, 0.65, 0.72), false, 1.5)
	draw_line(screen.position + Vector2(8.0, screen.size.y * 0.70),
		screen.position + Vector2(screen.size.x - 8.0, screen.size.y * 0.70),
		Color(0.12, 0.52, 0.6), 1.5)
	draw_polyline(PackedVector2Array([
		screen.position + Vector2(8.0, screen.size.y * 0.54),
		screen.position + Vector2(screen.size.x * 0.32, screen.size.y * 0.34),
		screen.position + Vector2(screen.size.x * 0.57, screen.size.y * 0.57),
		screen.position + Vector2(screen.size.x - 8.0, screen.size.y * 0.22)
	]), Color(0.25, 0.9, 0.8), 2.0, true)

	# Climate controls and illuminated buttons.
	for i in 3:
		var cx := w * 0.75 + i * 34.0
		draw_circle(Vector2(cx, h * 0.86), 9.0, BODY)
		draw_arc(Vector2(cx, h * 0.86), 7.0, 0.0, TAU, 24, METAL, 1.5)
		draw_line(Vector2(cx, h * 0.86), Vector2(cx + 3.0, h * 0.86 - 4.0),
			Color(0.25, 0.78, 0.85), 1.5)
	if braking:
		draw_circle(Vector2(w * 0.66, h * 0.755), 8.0, Color(1.0, 0.16, 0.1))

	# Rear-view mirror and blue-tinted reflective surface.
	draw_line(Vector2(w * 0.80, 0.0), Vector2(w * 0.80, h * 0.17), BODY, 7.0)
	var mirror := Rect2(w * 0.80 - 72.0, h * 0.17, 144.0, 42.0)
	draw_rect(mirror, BODY, true, 6.0)
	draw_rect(mirror.grow(-5.0), Color(0.35, 0.45, 0.58, 0.88), true, 4.0)
	draw_line(mirror.position + Vector2(8, 8), mirror.position + Vector2(48, 8),
		Color(0.65, 0.75, 0.85, 0.5), 1.0)

	# Forearms behind the wheel, then the leather wheel and its moving spokes.
	var hub := Vector2(w * 0.5, h - 40.0)
	var radius := minf(h * 0.33, w * 0.19)
	var turn := steering * 1.5
	var left_grip := hub + Vector2.from_angle(PI * 1.22 + turn) * radius * 0.82
	var right_grip := hub + Vector2.from_angle(PI * 1.78 + turn) * radius * 0.82
	_shape([Vector2(w * 0.36, h), Vector2(w * 0.405, h),
		left_grip + Vector2(-5, 15), left_grip + Vector2(-17, 24)], HAND)
	_shape([Vector2(w * 0.64, h), Vector2(w * 0.595, h),
		right_grip + Vector2(5, 15), right_grip + Vector2(17, 24)], HAND)
	for angle: float in [PI * 0.04, PI * 0.96, PI * 0.5]:
		draw_line(hub, hub + Vector2.from_angle(angle + turn) * radius,
			Color(0.12, 0.12, 0.14), 24.0, true)
	draw_arc(hub, radius, 0.0, TAU, 96, Color(0.025, 0.025, 0.03), 34.0, true)
	draw_arc(hub, radius - 13.0, 0.0, TAU, 96, Color(0.28, 0.29, 0.32), 2.0, true)
	draw_arc(hub, radius + 4.0, -PI * 0.5 - 0.07 + turn,
		-PI * 0.5 + 0.07 + turn, 8, Color(0.9, 0.16, 0.1), 24.0, true)
	# Hands wrap around the wheel at the 10 and 2 o'clock positions.
	for grip: Vector2 in [left_grip, right_grip]:
		draw_circle(grip, 14.0, HAND)
		draw_circle(grip + Vector2(0, -3), 9.0, HAND_LIGHT)
		for finger in 3:
			draw_line(grip + Vector2(-7.0 + finger * 6.0, 2.0),
				grip + Vector2(-8.0 + finger * 6.0, 10.0), HAND, 3.0, true)
	draw_circle(hub, 18.0, Color(0.045, 0.05, 0.06))
	draw_circle(hub, 12.0, METAL)
	draw_circle(hub, 5.0, Color(0.9, 0.16, 0.1))


func _shape(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)
