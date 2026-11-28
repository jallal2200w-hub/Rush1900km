extends Node
## Drives the real scenes through input events and checks the results.

var _failures := 0
var _checks := 0
var _game: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.save_path = "user://test_settings.cfg"
	Settings.quality = Settings.Quality.HIGH
	Settings.steering_sensitivity = 1.0
	Settings.camera_distance = 1.0
	await _test_maps()
	await _test_menu()
	await _test_driving()
	await _test_touch()
	await _test_pause()
	await _test_walls_and_reset()
	await _test_lap()
	await _test_return_to_menu()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.save_path))
	print("\n%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("  ok    ", message)
	else:
		_failures += 1
		print("  FAIL  ", message)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _seconds(value: float) -> void:
	await _frames(int(value * 60.0))


func _release_inputs() -> void:
	for action: String in ["accelerate", "brake", "steer_left", "steer_right"]:
		Input.action_release(action)


func _test_maps() -> void:
	print("maps")
	var provider := MapDataProvider.create_from_config()
	var roads := provider.load_roads()
	check(roads.size() == 1 and roads[0].closed, "active map loads the closed test circuit")
	check(roads[0].length() > 2500.0, "circuit is %.0f m long" % roads[0].length())
	var spawn := MapDataProvider.spawn_transform(roads[0])
	check(roads[0].closest(spawn.origin).distance < roads[0].width * 0.5, "spawn point is on the road")
	var north := GeoProjection.to_local(GeoProjection.TEHRAN_LAT + 0.01, GeoProjection.TEHRAN_LON)
	check(absf(north.z + 1113.2) < 1.0 and absf(north.x) < 0.01, "projection: 0.01 deg north is about 1113 m")
	var geo := MapDataProvider.create_from_config("res://tests/fixtures/geojson_map.json")
	var geo_roads := geo.load_roads()
	check(geo_roads.size() == 2, "GeoJSON provider reads LineStrings only")
	check(geo_roads[0].name == "long" and geo_roads[0].lanes == 3, "longest road first, lanes parsed")
	check(absf(geo_roads[0].length() - 1113.2) < 2.0, "GeoJSON road length matches the coordinates")
	var world := World.new()
	world.map_config_path = "res://tests/fixtures/geojson_map.json"
	add_child(world)
	check(world.load_error.is_empty() and world.roads.size() == 2, "world builds from a GeoJSON map")
	world.queue_free()
	var broken := LocalRouteProvider.new("res://missing.json")
	check(broken.load_roads().is_empty() and not broken.last_error.is_empty(), "missing map is reported")
	await _frames(2)


func _test_menu() -> void:
	print("menu")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(240)
	var menu := get_tree().current_scene
	check(menu.name == "MainMenu", "main menu opens")
	menu.settings_button.pressed.emit()
	check(menu.settings_panel.visible, "settings button opens settings")
	menu.settings_panel.quality_button.pressed.emit()
	menu.settings_panel.steering_slider.value = 1.2
	menu.settings_panel.close()
	check(not menu.settings_panel.visible, "settings close")
	Settings.quality = Settings.Quality.HIGH
	Settings.steering_sensitivity = 1.0
	Settings.load_settings()
	check(Settings.quality == Settings.Quality.LOW and is_equal_approx(Settings.steering_sensitivity, 1.2), "settings persist")
	check(not menu.world.sun.shadow_enabled, "low quality disables shadows")
	Settings.quality = Settings.Quality.HIGH
	Settings.steering_sensitivity = 1.0
	Settings.changed.emit()
	menu.start_button.pressed.emit()
	await _frames(180)
	_game = get_tree().current_scene
	check(_game != null and _game.name == "Game", "start button opens the game")


func _test_driving() -> void:
	print("driving")
	var car: CarController = _game.car
	await _seconds(1.0)
	check(car.is_on_floor() and absf(car.global_position.y) < 0.1, "car rests on the ground")
	check(car.speed_kmh() < 0.5, "car is stationary without input")
	var start := car.global_position
	var forward := car.forward_direction()
	Input.action_press("accelerate")
	await _seconds(5.0)
	check(car.speed_kmh() > 100.0, "throttle: %.0f km/h after 5 s" % car.speed_kmh())
	check((car.global_position - start).dot(forward) > 60.0, "car moves forwards")
	check(car.distance_driven > 60.0, "odometer counts distance")
	var to_car: Vector3 = car.global_position - _game.camera.global_position
	check(to_car.dot(car.forward_direction()) > 3.0 and to_car.length() < 14.0, "camera stays behind the car")
	Input.action_release("accelerate")
	var coasting := car.speed
	await _seconds(1.0)
	check(car.speed < coasting, "car coasts down without throttle")
	Input.action_press("brake")
	var frames := 0
	while car.speed > 0.0 and frames < 300:
		await _frames(1)
		frames += 1
	check(frames < 200, "brake stops the car in %.1f s" % (frames / 60.0))
	await _seconds(2.0)
	check(car.speed < -3.0, "holding brake reverses")
	Input.action_release("brake")
	_game.reset_car()
	for side: Array in [["steer_right", 1.0], ["steer_left", -1.0]]:
		_game.car.teleport(_game.world.spawn_transform())
		Input.action_press("accelerate")
		await _seconds(1.2)
		var before := car.forward_direction()
		Input.action_press(side[0])
		await _seconds(0.5)
		# A negative angle around +Y is a turn to the right.
		var turned: float = -before.signed_angle_to(car.forward_direction(), Vector3.UP)
		check(turned * side[1] > 0.1, "%s turns the correct way" % side[0])
		_release_inputs()


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	get_viewport().push_input(event, true)


func _center(button: TouchButton) -> Vector2:
	return button.global_position + button.size * 0.5


func _test_touch() -> void:
	print("touch controls")
	var controls: TouchControls = _game.controls
	var screen := get_viewport().get_visible_rect()
	for button: TouchButton in [controls.left, controls.right, controls.gas, controls.brake, controls.pause_button, controls.reset_button]:
		check(screen.encloses(Rect2(button.global_position, button.size)), "button %d is on screen" % button.icon)
	_game.car.teleport(_game.world.spawn_transform())
	_touch(0, _center(controls.gas), true)
	_touch(1, _center(controls.left), true)
	await _frames(3)
	check(Input.is_action_pressed("accelerate") and Input.is_action_pressed("steer_left"), "two fingers: gas and left")
	_drag(1, _center(controls.right))
	await _frames(3)
	check(Input.is_action_pressed("steer_right") and not Input.is_action_pressed("steer_left"), "thumb slides left to right")
	check(Input.is_action_pressed("accelerate"), "gas stays held while steering changes")
	await _seconds(1.0)
	check(_game.car.speed > 3.0, "touch gas drives the car")
	_touch(1, _center(controls.right), false)
	_touch(0, _center(controls.gas), false)
	await _frames(3)
	check(not Input.is_action_pressed("accelerate") and not Input.is_action_pressed("steer_right"), "lifting fingers releases actions")
	_touch(0, _center(controls.brake), true)
	await _frames(2)
	check(Input.is_action_pressed("brake"), "brake button")
	_touch(0, _center(controls.brake), false)
	_game.car.teleport(Transform3D(Basis.IDENTITY, Vector3(40, 0.05, 0)))
	_touch(0, _center(controls.reset_button), true)
	_touch(0, _center(controls.reset_button), false)
	await _frames(3)
	check(_game.world.closest_road(_game.car.global_position).distance < 8.0, "reset button returns the car to the road")


func _test_pause() -> void:
	print("pause")
	var controls: TouchControls = _game.controls
	_touch(0, _center(controls.gas), true)
	_touch(1, _center(controls.pause_button), true)
	_touch(1, _center(controls.pause_button), false)
	await _frames(3)
	check(get_tree().paused and _game.pause_menu.visible, "pause button works while gas is held")
	check(not Input.is_action_pressed("accelerate"), "pausing releases held actions")
	var frozen: Vector3 = _game.car.global_position
	await _frames(20)
	check(_game.car.global_position == frozen, "car is frozen while paused")
	_game.pause_menu.settings_button.pressed.emit()
	check(_game.pause_menu.settings_panel.visible, "settings open from pause menu")
	_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(get_tree().paused and not _game.pause_menu.settings_panel.visible, "back closes settings first")
	_game.pause_menu.resume_button.pressed.emit()
	await _frames(3)
	check(not get_tree().paused and controls.visible, "resume button")
	_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(get_tree().paused, "Android back pauses")
	_game.pause_menu.reset_button.pressed.emit()
	await _frames(3)
	check(not get_tree().paused, "reset from pause menu resumes")


func _test_walls_and_reset() -> void:
	print("barriers")
	var car: CarController = _game.car
	var road: RoadPath = _game.world.roads[0]
	var limit := road.width * 0.5 + RoadBuilder.RAIL_OFFSET
	# Head on into the right-hand barrier.
	var spawn: Transform3D = _game.world.spawn_transform()
	car.teleport(Transform3D(spawn.basis.rotated(Vector3.UP, -PI * 0.5), spawn.origin))
	Input.action_press("accelerate")
	await _seconds(3.0)
	Input.action_release("accelerate")
	check(road.closest(car.global_position).distance < limit, "head-on crash stays inside the barrier")
	check(car.speed < 3.0, "head-on crash stops the car")
	var stuck := car.global_position
	Input.action_press("brake")
	await _seconds(2.0)
	Input.action_release("brake")
	check(car.global_position.distance_to(stuck) > 3.0, "car can reverse away from the barrier")
	# Reckless driving at full throttle must never leave the road.
	car.teleport(spawn)
	var random := RandomNumberGenerator.new()
	random.seed = 42
	var worst := 0.0
	var height := 0.0
	var travelled := car.distance_driven
	Input.action_press("accelerate")
	for step in 180:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		var choice := random.randi_range(0, 2)
		if choice > 0:
			Input.action_press("steer_left" if choice == 1 else "steer_right")
		for i in 30:
			await _frames(1)
			worst = maxf(worst, road.closest(car.global_position).distance)
			height = maxf(height, absf(car.global_position.y))
	_release_inputs()
	check(worst < limit, "90 s of random steering: max %.2f m from centre (barrier %.2f)" % [worst, limit])
	check(height < 0.2, "car never leaves the ground (max %.3f m)" % height)
	check(car.distance_driven - travelled > 500.0, "car keeps moving along barriers (%.0f m)" % (car.distance_driven - travelled))


## An autopilot using only the four actions completes one lap.
func _test_lap() -> void:
	print("lap")
	var car: CarController = _game.car
	var road: RoadPath = _game.world.roads[0]
	car.teleport(_game.world.spawn_transform())
	var index := 0
	var passed := 0
	var frames := 0
	var worst := 0.0
	while passed < road.points.size() and frames < 60 * 240:
		var best := index
		for offset in 12:
			var candidate := (index + offset) % road.points.size()
			if car.global_position.distance_to(road.points[candidate]) < car.global_position.distance_to(road.points[best]):
				best = candidate
		passed += posmod(best - index, road.points.size())
		index = best
		var look := road.points[(index + 4) % road.points.size()]
		var angle := car.forward_direction().signed_angle_to((look - car.global_position).normalized(), Vector3.UP)
		_release_inputs()
		if angle < -0.04:
			Input.action_press("steer_right", clampf(-angle * 4.0, 0.3, 1.0))
		elif angle > 0.04:
			Input.action_press("steer_left", clampf(angle * 4.0, 0.3, 1.0))
		if car.speed_kmh() < 110.0:
			Input.action_press("accelerate")
		worst = maxf(worst, road.closest(car.global_position).distance)
		await _frames(1)
		frames += 1
	_release_inputs()
	check(passed >= road.points.size(), "autopilot completes a lap in %.0f s" % (frames / 60.0))
	check(worst < road.width * 0.5, "lap stays on the asphalt (max %.2f m)" % worst)


func _test_return_to_menu() -> void:
	print("return")
	_game.set_paused(true)
	_game.pause_menu.menu_button.pressed.emit()
	await _frames(10)
	check(get_tree().current_scene.name == "MainMenu" and not get_tree().paused, "main menu button")
	get_tree().current_scene.start_button.pressed.emit()
	await _frames(15)
	check(get_tree().current_scene.name == "Game", "game can be started again")
	check(not Input.is_action_pressed("accelerate"), "no stuck input after restart")
