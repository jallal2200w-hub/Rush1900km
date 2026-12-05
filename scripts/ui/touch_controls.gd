class_name TouchControls
extends Control
## Multi-touch driving controls. Each finger is tracked separately, so gas and
## steering work together and a thumb can slide between left and right.

signal pause_requested
signal reset_requested
signal view_requested
signal walk_toggle_requested
signal jump_requested
signal parachute_requested

const MOUSE_POINTER := -100

var left: TouchButton
var right: TouchButton
var gas: TouchButton
var brake: TouchButton
var pause_button: TouchButton
var reset_button: TouchButton
var view_button: TouchButton
var walk_forward: TouchButton
var walk_back: TouchButton
var walk_left: TouchButton
var walk_right: TouchButton
var walk_toggle: TouchButton
var jump_button: TouchButton
var parachute_button: TouchButton
var walk_mode := false

var _buttons: Array[TouchButton] = []
## pointer id -> TouchButton currently under that finger.
var _pointers: Dictionary = {}


func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left = _add(TouchButton.Icon.LEFT, "steer_left", 88.0, UiStyle.ACCENT)
	right = _add(TouchButton.Icon.RIGHT, "steer_right", 88.0, UiStyle.ACCENT)
	gas = _add(TouchButton.Icon.GAS, "accelerate", 102.0, Color(0.15, 0.9, 0.55))
	brake = _add(TouchButton.Icon.BRAKE, "brake", 82.0, Color(1.0, 0.25, 0.22))
	pause_button = _add(TouchButton.Icon.PAUSE, "", 40.0, UiStyle.WARM)
	reset_button = _add(TouchButton.Icon.RESET, "", 40.0, UiStyle.WARM)
	view_button = _add(TouchButton.Icon.VIEW, "", 40.0, UiStyle.WARM)
	view_button.tapped.connect(view_requested.emit)
	walk_forward = _add(TouchButton.Icon.UP, "walk_forward", 76.0, UiStyle.ACCENT)
	walk_back = _add(TouchButton.Icon.DOWN, "walk_back", 76.0, UiStyle.ACCENT)
	walk_left = _add(TouchButton.Icon.LEFT, "walk_left", 76.0, UiStyle.ACCENT)
	walk_right = _add(TouchButton.Icon.RIGHT, "walk_right", 76.0, UiStyle.ACCENT)
	walk_toggle = _add(TouchButton.Icon.WALK, "", 52.0, UiStyle.WARM)
	walk_toggle.tapped.connect(walk_toggle_requested.emit)
	jump_button = _add(TouchButton.Icon.JUMP, "", 54.0, UiStyle.WARM)
	parachute_button = _add(TouchButton.Icon.PARACHUTE, "", 54.0, UiStyle.ACCENT)
	jump_button.tapped.connect(jump_requested.emit)
	parachute_button.tapped.connect(parachute_requested.emit)
	set_walk_mode(false)
	pause_button.tapped.connect(pause_requested.emit)
	reset_button.tapped.connect(reset_requested.emit)
	resized.connect(layout)
	layout()


func layout() -> void:
	var margin := UiStyle.safe_margins(get_viewport())
	var low := size.y - margin.w
	var far := size.x - margin.z
	left.set_center(Vector2(margin.x + 122.0, low - 125.0))
	right.set_center(Vector2(margin.x + 326.0, low - 125.0))
	gas.set_center(Vector2(far - 135.0, low - 150.0))
	brake.set_center(Vector2(far - 350.0, low - 108.0))
	pause_button.set_center(Vector2(far - 66.0, margin.y + 62.0))
	reset_button.set_center(Vector2(far - 172.0, margin.y + 62.0))
	view_button.set_center(Vector2(far - 278.0, margin.y + 62.0))
	walk_left.set_center(Vector2(margin.x + 115.0, low - 105.0))
	walk_right.set_center(Vector2(margin.x + 285.0, low - 105.0))
	walk_forward.set_center(Vector2(far - 125.0, low - 190.0))
	walk_back.set_center(Vector2(far - 125.0, low - 45.0))
	walk_toggle.set_center(Vector2(far - 70.0, margin.y + 145.0))
	jump_button.set_center(Vector2(far - 205.0, margin.y + 145.0))
	parachute_button.set_center(Vector2(far - 340.0, margin.y + 145.0))


func set_walk_mode(value: bool) -> void:
	walk_mode = value
	for button: TouchButton in [left, right, gas, brake, reset_button]:
		button.visible = not value
	view_button.visible = true
	for button: TouchButton in [walk_forward, walk_back, walk_left, walk_right]:
		button.visible = value
	walk_toggle.visible = value
	jump_button.visible = value
	parachute_button.visible = value
	release_all()
	layout()


func release_all() -> void:
	_pointers.clear()
	_refresh()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index, event.position)
		else:
			_release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		# A real mouse (desktop testing). Mouse events emulated from touch are skipped.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(MOUSE_POINTER, event.position)
			else:
				_release(MOUSE_POINTER, event.position, false)
		elif event is InputEventMouseMotion and _pointers.has(MOUSE_POINTER):
			_move(MOUSE_POINTER, event.position)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				release_all()
		NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_FOCUS_OUT:
			release_all()


func _press(pointer: int, point: Vector2) -> void:
	var button := _button_at(point)
	if button:
		_pointers[pointer] = button
		_refresh()


func _move(pointer: int, point: Vector2) -> void:
	if not _pointers.has(pointer):
		return
	var current: TouchButton = _pointers[pointer]
	if current.action.is_empty():
		return
	var next := _button_at(point)
	if next and not next.action.is_empty() and next != current:
		_pointers[pointer] = next
		_refresh()


func _release(pointer: int, point: Vector2, canceled: bool) -> void:
	if not _pointers.has(pointer):
		return
	var button: TouchButton = _pointers[pointer]
	_pointers.erase(pointer)
	_refresh()
	if button.action.is_empty() and not canceled and button.contains(point):
		button.tapped.emit()


func _button_at(point: Vector2) -> TouchButton:
	for button in _buttons:
		if button.contains(point):
			return button
	return null


func _refresh() -> void:
	var active := _pointers.values()
	for button in _buttons:
		var down := button in active
		if down == button.held:
			continue
		button.held = down
		if button.action.is_empty():
			continue
		if down:
			Input.action_press(button.action)
		else:
			Input.action_release(button.action)


func _add(icon: TouchButton.Icon, action: String, radius: float, tint: Color) -> TouchButton:
	var button := TouchButton.new()
	button.setup(icon, action, radius, tint)
	add_child(button)
	_buttons.append(button)
	return button
