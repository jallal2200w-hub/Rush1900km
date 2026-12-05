class_name TouchButton
extends Control
## Round on-screen button. Touch handling lives in TouchControls (multi-touch).

signal tapped

enum Icon { LEFT, RIGHT, GAS, BRAKE, PAUSE, RESET, VIEW, UP, DOWN, WALK, JUMP, PARACHUTE }

var icon: Icon
## Input action held while pressed; empty for tap buttons.
var action := ""
var radius := 80.0
var tint := UiStyle.ACCENT
var held := false:
	set(value):
		if held != value:
			held = value
			queue_redraw()


func setup(new_icon: Icon, new_action: String, new_radius: float, new_tint: Color) -> void:
	icon = new_icon
	action = new_action
	radius = new_radius
	tint = new_tint
	size = Vector2.ONE * radius * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_center(center: Vector2) -> void:
	position = center - size * 0.5


## Slightly larger than the drawing so fingers do not miss.
func contains(point: Vector2) -> bool:
	return point.distance_to(global_position + size * 0.5) <= radius * 1.12


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, radius, Color(tint, 0.55) if held else Color(0.02, 0.04, 0.09, 0.5))
	draw_arc(center, radius - 3.0, 0.0, TAU, 64, Color(tint, 1.0 if held else 0.85), 5.0, true)
	var s := radius * 0.42
	var white := Color(1, 1, 1, 0.95)
	match icon:
		Icon.LEFT:
			_polygon([Vector2(-s, 0), Vector2(s * 0.6, -s), Vector2(s * 0.6, s)], white)
		Icon.RIGHT:
			_polygon([Vector2(s, 0), Vector2(-s * 0.6, s), Vector2(-s * 0.6, -s)], white)
		Icon.GAS:
			_polygon([Vector2(0, -s * 1.15), Vector2(s * 0.8, -s * 0.05), Vector2(-s * 0.8, -s * 0.05)], white)
			_caption("گاز", white)
		Icon.BRAKE:
			draw_rect(Rect2(center + Vector2(-s * 0.6, -s * 1.0), Vector2(s * 1.2, s * 0.8)), white)
			_caption("ترمز", white)
		Icon.PAUSE:
			for x: float in [-0.65, 0.2]:
				draw_rect(Rect2(center + Vector2(s * x, -s * 0.75), Vector2(s * 0.45, s * 1.5)), white)
		Icon.VIEW:
			# A camera: switches between the inside and outside views.
			draw_rect(Rect2(center + Vector2(-s * 0.95, -s * 0.45), Vector2(s * 1.35, s * 1.1)), white)
			_polygon([Vector2(s * 0.45, s * 0.1), Vector2(s * 1.0, -s * 0.5), Vector2(s * 1.0, s * 0.7)], white)
			draw_circle(center + Vector2(-s * 0.55, -s * 0.75), s * 0.28, white)
			draw_circle(center + Vector2(s * 0.1, -s * 0.75), s * 0.28, white)
		Icon.UP:
			_polygon([Vector2(0, -s), Vector2(s, s * 0.55), Vector2(-s, s * 0.55)], white)
		Icon.DOWN:
			_polygon([Vector2(0, s), Vector2(-s, -s * 0.55), Vector2(s, -s * 0.55)], white)
		Icon.JUMP:
			_polygon([Vector2(0, -s), Vector2(s, s * 0.75), Vector2(-s, s * 0.75)], white)
			_caption("پرش", white)
		Icon.PARACHUTE:
			draw_arc(center + Vector2(0, -s * 0.2), s, PI, TAU, 32, white, 5.0, true)
			draw_line(center + Vector2(-s, -s * 0.2), center + Vector2(0, s), white, 4.0)
			draw_line(center + Vector2(s, -s * 0.2), center + Vector2(0, s), white, 4.0)
			_caption("چتر", white)
		Icon.WALK:
			draw_circle(center + Vector2(0, -s * 0.8), s * 0.28, white)
			draw_line(center + Vector2(0, -s * 0.45), center + Vector2(0, s * 0.35), white, 5.0)
			draw_line(center + Vector2(0, -s * 0.1), center + Vector2(-s * 0.55, s * 0.3), white, 5.0)
			draw_line(center + Vector2(0, -s * 0.1), center + Vector2(s * 0.55, s * 0.2), white, 5.0)
			draw_line(center + Vector2(0, s * 0.3), center + Vector2(-s * 0.35, s), white, 5.0)
			draw_line(center + Vector2(0, s * 0.3), center + Vector2(s * 0.35, s), white, 5.0)
		Icon.RESET:
			draw_arc(center, s * 0.85, -PI * 0.25, PI * 1.45, 32, white, 6.0, true)
			var tip := Vector2.from_angle(-PI * 0.25) * s * 0.85
			_polygon([tip + Vector2(-s * 0.55, -s * 0.15), tip + Vector2(s * 0.3, -s * 0.55), tip + Vector2(s * 0.2, s * 0.4)], white)


func _polygon(offsets: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for offset: Vector2 in offsets:
		points.append(size * 0.5 + offset)
	draw_colored_polygon(points, color)


func _caption(text: String, color: Color) -> void:
	var font_size := int(radius * 0.34)
	draw_string(UiStyle.BOLD, Vector2(0, size.y * 0.5 + radius * 0.52), text,
		HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
