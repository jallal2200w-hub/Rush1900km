extends SceneTree
## Loads the real scenes and drives them with simulated screen touches.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/scene_test.gd

const TestCase := preload("res://tests/test_case.gd")

var t := TestCase.new()


func _initialize() -> void:
	_run()


func _run() -> void:
	var path := "user://scene_test.cfg"
	DirAccess.remove_absolute(path)
	await process_frame

	print("Main menu")
	var menu: Control = (load("res://scenes/boot/boot.tscn") as PackedScene).instantiate()
	menu.set("settings", GameSettings.new(path))
	root.add_child(menu)
	await process_frame
	var start: Button = menu.get("start_button")
	t.check(start != null and start.is_visible_in_tree(), "start button exists")
	t.check(start.pressed.get_connections().size() == 1, "start button is connected")
	menu.queue_free()
	await process_frame

	print("Driving scene with touch input")
	var drive: Node3D = (load("res://scenes/game/drive.tscn") as PackedScene).instantiate()
	drive.set("settings", GameSettings.new(path))
	root.add_child(drive)
	await _frames(5)
	var hud: Hud = drive.get("hud")
	var session: DriveSession = drive.get("session")
	var touch := hud.touch
	var rects := touch.button_rects()
	var screen := Rect2(Vector2.ZERO, touch.size)
	var inside := true
	for name: String in rects:
		inside = inside and screen.encloses(rects[name])
		for other: String in rects:
			if other != name:
				inside = inside and not (rects[name] as Rect2).intersects(rects[other])
	t.check(inside, "touch buttons are on screen and do not overlap", str(touch.size))

	_touch(touch, 0, "gas", true)
	await _frames(120)
	var after_gas := session.car.speed
	t.check(after_gas > 20.0, "gas button accelerates", str(after_gas))
	t.near(hud.gauge.speed_kmh, session.car.speed_kmh(), 0.01, "gauge shows the real speed")

	var heading := session.yaw
	_touch(touch, 1, "left", true)
	await _frames(30)
	t.check(angle_difference(heading, session.yaw) > 0.05, "steering left works while holding gas")
	t.check(session.car.speed > after_gas, "two fingers work together")
	heading = session.yaw
	_drag(touch, 1, "right")
	await _frames(30)
	t.check(angle_difference(heading, session.yaw) < -0.05, "sliding to the right button steers right")
	_touch(touch, 1, "right", false)
	_touch(touch, 0, "gas", false)

	_touch(touch, 0, "brake", true)
	await _frames(300)
	t.near(session.car.speed, 0.0, 0.001, "brake button stops the car")
	_touch(touch, 0, "brake", false)

	_touch(touch, 0, "gear", true)
	_touch(touch, 0, "gear", false)
	_touch(touch, 0, "gas", true)
	await _frames(90)
	t.check(session.car.speed < -3.0, "reverse gear drives backwards", str(session.car.speed))
	_touch(touch, 0, "gas", false)

	_touch(touch, 0, "pause", true)
	_touch(touch, 0, "pause", false)
	await _frames(3)
	var menu_layer: PauseMenu = drive.get("pause_menu")
	t.check(paused and menu_layer.visible, "pause button pauses")
	var frozen := session.position
	await _frames(20)
	t.check(session.position == frozen, "nothing moves while paused")
	# Tap the real resume button through the same input path a phone uses.
	var resume: Button = null
	for node in menu_layer.find_children("*", "Button", true, false):
		if (node as Button).text == "ادامه":
			resume = node
	var tap := root.get_final_transform() * resume.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = tap
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)
	t.check(not paused and touch.visible, "tapping resume continues the game")

	drive.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	t.check(paused, "Android back button pauses")
	drive.call("restart")
	await _frames(3)
	var fresh: DriveSession = drive.get("session")
	t.check(not paused and fresh != session and fresh.car.speed == 0.0, "restart resets the drive")

	print("Long run through the real scene")
	var bot := AutoDriver.new()
	var stages := {}
	for i in 60 * 200:
		drive.set("input_override", bot.drive(fresh))
		await physics_frame
		stages[SpeedStages.stage_for(fresh.car.speed_kmh())] = true
		if fresh.laps.laps >= 1:
			break
	t.check(stages.size() == 6, "all six stages appear in play", str(stages.keys()))
	t.check(fresh.laps.laps >= 1, "a lap completes in the real scene")
	t.check(GameSettings.new(path).best_lap > 0.0, "best lap is saved on the device")

	drive.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	quit(t.finish("Scene tests"))


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _point(touch: TouchControls, button: String) -> Vector2:
	var rect: Rect2 = touch.button_rects()[button]
	return touch.get_global_transform_with_canvas() * rect.get_center()


func _touch(touch: TouchControls, finger: int, button: String, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = _point(touch, button)
	event.pressed = pressed
	root.push_input(event, true)


func _drag(touch: TouchControls, finger: int, button: String) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = _point(touch, button)
	root.push_input(event, true)
