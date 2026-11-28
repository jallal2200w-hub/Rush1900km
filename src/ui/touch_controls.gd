class_name TouchControls
extends Control
## On-screen multi-touch controls: steering, gas, brake, gear and pause.
## Fingers may slide from one button to another.

signal gear_pressed
signal pause_pressed

const FONT: Font = preload("res://assets/fonts/DejaVuSans-Bold.ttf")
const HELD: Array[String] = ["left", "right", "gas", "brake"]

var reverse_selected: bool = false:
	set(value):
		reverse_selected = value
		queue_redraw()

var _fingers: Dictionary = {}  # finger index -> position
var _pause_finger: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Button areas in local coordinates, anchored to the bottom corners.
func button_rects() -> Dictionary:
	var w := size.x
	var h := size.y
	return {
		"left": Rect2(24.0, h - 184.0, 150.0, 160.0),
		"right": Rect2(192.0, h - 184.0, 150.0, 160.0),
		"gas": Rect2(w - 174.0, h - 244.0, 150.0, 220.0),
		"brake": Rect2(w - 342.0, h - 184.0, 150.0, 160.0),
		"gear": Rect2(w - 342.0, h - 292.0, 150.0, 90.0),
		"pause": Rect2(24.0, 24.0, 86.0, 76.0),
	}


func is_held(button: String) -> bool:
	var rect: Rect2 = button_rects()[button]
	for point: Vector2 in _fingers.values():
		if rect.has_point(point):
			return true
	return false


func current_input() -> DriveInput:
	var steer := float(is_held("right")) - float(is_held("left"))
	return DriveInput.make(float(is_held("gas")), float(is_held("brake")), steer)


func release_all() -> void:
	_fingers.clear()
	_pause_finger = -1
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var local := _to_local_point(touch.position)
		var rects := button_rects()
		if touch.pressed and not touch.canceled:
			_fingers[touch.index] = local
			if (rects["gear"] as Rect2).has_point(local):
				gear_pressed.emit()
			elif (rects["pause"] as Rect2).has_point(local):
				_pause_finger = touch.index
		else:
			_fingers.erase(touch.index)
			# Pause on release, so the same touch cannot also press a menu button.
			if touch.index == _pause_finger:
				_pause_finger = -1
				if not touch.canceled and (rects["pause"] as Rect2).has_point(local):
					get_viewport().set_input_as_handled()
					pause_pressed.emit()
		queue_redraw()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _fingers.has(drag.index):
			_fingers[drag.index] = _to_local_point(drag.position)
			queue_redraw()


func _to_local_point(viewport_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * viewport_point


func _draw() -> void:
	var rects := button_rects()
	for button: String in rects:
		var rect: Rect2 = rects[button]
		var held := HELD.has(button) and is_held(button)
		var base := Color(0.04, 0.07, 0.12, 0.55)
		if button == "gas":
			base = Color(0.05, 0.45, 0.2, 0.6)
		elif button == "brake":
			base = Color(0.55, 0.08, 0.08, 0.6)
		var style := StyleBoxFlat.new()
		style.bg_color = base.lightened(0.35) if held else base
		style.border_color = Color(1, 1, 1, 0.9 if held else 0.45)
		style.set_border_width_all(3)
		style.set_corner_radius_all(24)
		draw_style_box(style, rect)
		var c := rect.get_center()
		match button:
			"left":
				_arrow(c, -1.0)
			"right":
				_arrow(c, 1.0)
			"gas":
				_label("گاز", c, 34)
			"brake":
				_label("ترمز", c, 30)
			"gear":
				_label("دنده عقب" if reverse_selected else "دنده جلو", c, 22)
			"pause":
				draw_rect(Rect2(c + Vector2(-16.0, -18.0), Vector2(11.0, 36.0)), Color.WHITE)
				draw_rect(Rect2(c + Vector2(5.0, -18.0), Vector2(11.0, 36.0)), Color.WHITE)


func _arrow(center: Vector2, direction: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(40.0 * direction, 0.0),
		center + Vector2(-28.0 * direction, -44.0),
		center + Vector2(-28.0 * direction, 44.0),
	]), Color.WHITE)


func _label(text: String, center: Vector2, font_size: int) -> void:
	draw_string(FONT, center + Vector2(-70.0, font_size * 0.35), text,
		HORIZONTAL_ALIGNMENT_CENTER, 140.0, font_size, Color.WHITE)
