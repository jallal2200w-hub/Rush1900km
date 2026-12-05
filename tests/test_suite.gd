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
	Settings.cockpit_view = false
	Settings.sound_on = true
	await _test_maps()
	await _test_menu()
	await _test_driving()
	await _test_touch()
	await _test_walk_mode()
	await _test_pause()
	await _test_walls_and_reset()
	await _test_top_speed()
	await _test_features()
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
	check(provider is OsmStraightProvider and roads.size() == 1 and not roads[0].closed, "active map is the straight Hemmat road")
	check(roads[0].length() > 8000.0, "road is %.0f m long" % roads[0].length())
	var straight := true
	for point in roads[0].points:
		straight = straight and is_zero_approx(point.x)
	check(straight, "the road is perfectly straight")
	var city: CityData = (provider as OsmStraightProvider).city
	print("    buildings %d, trees %d, parks %d, footbridges %d, Milad s=%.0f x=%.0f" % [city.buildings.size(),
		city.trees.size(), city.green.size(), city.bridges.size(), city.milad.x, city.milad.y])
	check(city.buildings.size() > 100, "mapped buildings are loaded")
	check(city.bridges.size() > 0, "mapped pedestrian bridges are loaded")
	check(absf(city.milad.y) > 200.0 and absf(city.milad.y) < 3000.0, "Milad Tower stands beside the road")
	var spawn := MapDataProvider.spawn_transform(roads[0])
	check(roads[0].closest(spawn.origin).distance < roads[0].width * 0.5, "spawn point is on the road")
	var hadiths := Hadith.all()
	var sourced := hadiths.size() >= 5
	for item: Dictionary in hadiths:
		sourced = sourced and not str(item.get("ar", "")).is_empty() and not str(item.get("fa", "")).is_empty() \
			and not str(item.get("source", "")).is_empty()
	check(sourced, "every hadith has text, translation and source")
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
	var tower := MiladTower.new()
	add_child(tower)
	check(tower.interior != null, "Milad Tower builds its interior")
	check(tower.interior.has_node("Entrance") and tower.interior.has_node("Lobby"), "tower has an entrance and public lobby")
	check(tower.interior.has_node("ElevatorCore"), "tower has an elevator core")
	check(tower.interior.has_node("Restaurant") and tower.interior.has_node("ObservationDeck"), "tower has a restaurant and panoramic observation deck")
	check(tower.interior.get_node("Restaurant").get_child_count() >= 40, "restaurant includes dining tables, chairs and panoramic glass")
	check(tower.interior.get_node("ObservationDeck").get_child_count() >= 40, "observation deck includes viewing equipment and safety glass")
	tower.queue_free()
	var speedway := MapDataProvider.create_from_config("res://data/maps/speedway.json")
	var speedway_roads := speedway.load_roads()
	check(speedway is SpeedwayProvider and speedway_roads.size() == 1, "quiet speedway provider loads")
	check(speedway_roads[0].length() > 29900.0 and speedway_roads[0].length() < 30100.0, "speedway is 30 km long")
	check(speedway_roads[0].lanes == 6 and speedway_roads[0].guardrails, "speedway has six lanes and safety barriers")
	var speedway_world := World.new()
	speedway_world.map_config_path = "res://data/maps/speedway.json"
	add_child(speedway_world)
	check(speedway_world.speedway and speedway_world.city == null, "speedway world loads without Tehran city scenery")
	speedway_world.queue_free()
	var broken := LocalRouteProvider.new("res://missing.json")
	check(broken.load_roads().is_empty() and not broken.last_error.is_empty(), "missing map is reported")
	await _frames(2)


func _test_menu() -> void:
	print("menu")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(240)
	var menu := get_tree().current_scene
	check(menu.name == "MainMenu", "main menu opens")
	check(menu.start_button.text == "تهران پرترافیک" and menu.speedway_button.text == "آزادراه سرعت ۱۹۰۰", "start screen offers both driving routes")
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
	menu.garage_button.pressed.emit()
	await _frames(5)
	var garage := get_tree().current_scene
	check(garage != null and garage.name == "Garage", "garage opens from the main menu")
	garage.paint_buttons[1].pressed.emit()
	check(garage.selected_color == Color(0.62, 0.025, 0.035, 1.0), "garage previews the selected red paint")
	garage.save_button.pressed.emit()
	await _frames(5)
	menu = get_tree().current_scene
	check(menu != null and menu.name == "MainMenu", "saving the car returns to the main menu")
	check(Settings.car_paint_color == Color(0.62, 0.025, 0.035, 1.0), "garage paint choice is saved")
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
	for button: TouchButton in [controls.left, controls.right, controls.gas, controls.brake, controls.pause_button, controls.reset_button, controls.view_button]:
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


func _test_walk_mode() -> void:
	print("walking mode")
	var car: CarController = _game.car
	car.teleport(_game.world.spawn_transform())
	_game._toggle_walk_mode()
	await _frames(3)
	check(_game.pedestrian != null and not car.visible and not car.player_controlled, "player can leave the stopped car")
	check(_game.controls.walk_mode and _game.pedestrian.view_camera.current, "walking camera and touch controls activate")
	_game.toggle_view()
	check(_game.pedestrian.camera_mode == 1, "walking camera switches to third-person follow view")
	_game.toggle_view()
	check(_game.pedestrian.camera_mode == 0, "walking camera returns to first-person eye view")
	var start: Vector3 = _game.pedestrian.global_position
	Input.action_press("walk_forward")
	await _seconds(0.6)
	Input.action_release("walk_forward")
	check(_game.pedestrian.global_position.distance_to(start) > 1.0, "walking input moves the player")
	var tower: MiladTower = _game.milad_tower
	check(tower != null, "Milad Tower is available to the walking player")
	check(_game.world.get_node_or_null("City/MiladPedestrianApproach") != null, "a pedestrian path connects the highway verge to Milad Tower")
	_game.pedestrian.global_position = tower.to_global(Vector3(-30.0, 0.65, 0.0))
	await _frames(3)
	check(_game.milad_entry_button.visible, "enter button appears near the tower doors")
	_game.milad_entry_button.pressed.emit()
	await _frames(45)
	check(_game.inside_milad_lobby and tower.interior.entrance_open, "glass doors open and the player enters the lobby")
	await _frames(12)
	check(_game.pedestrian.global_position.distance_to(tower.to_global(Vector3(-20.0, 1.62, 0.0))) < 0.3, "player stands on the lobby floor")
	_game.pedestrian.global_position = tower.to_global(Vector3(2.2, 1.82, 0.0))
	await _frames(3)
	check(_game.elevator_board_button.visible, "elevator board button appears near the lobby lift")
	_game.elevator_board_button.pressed.emit()
	await _frames(3)
	check(_game.in_elevator and _game.pedestrian.get_parent() == tower.interior.elevator_cabin, "player boards the moving elevator cabin")
	_game.elevator_restaurant_button.pressed.emit()
	await _frames(225)
	check(not _game.in_elevator and _game.tower_floor == "restaurant", "elevator reaches the restaurant level")
	check(absf(_game.pedestrian.global_position.y - tower.global_position.y - 292.5) < 0.5, "player arrives at restaurant height")
	await _frames(3)
	_game.elevator_board_button.pressed.emit()
	await _frames(3)
	check(_game.in_elevator, "player can board the elevator from the restaurant")
	_game.elevator_deck_button.pressed.emit()
	await _frames(225)
	check(not _game.in_elevator and _game.tower_floor == "observation", "elevator reaches the observation deck")
	_game.pedestrian.global_position = tower.to_global(Vector3(2.2, 300.75, 0.0))
	_game.pedestrian.velocity = Vector3.ZERO
	await _frames(8)
	check(_game.pedestrian.is_on_floor(), "player is standing on the observation deck before jumping")
	_touch(0, _center(_game.controls.jump_button), true)
	_touch(0, _center(_game.controls.jump_button), false)
	await _frames(1)
	check(_game.pedestrian.jumping, "jump button launches the player from the observation deck")
	_touch(0, _center(_game.controls.parachute_button), true)
	_touch(0, _center(_game.controls.parachute_button), false)
	await _frames(1)
	check(_game.pedestrian.parachute_deployed, "parachute button deploys the canopy during the jump")
	check(is_instance_valid(_game.pedestrian.parachute_canopy), "parachute canopy is created")
	var canopy_start_scale: Vector3 = _game.pedestrian.parachute_canopy.scale
	await _frames(30)
	check(_game.pedestrian.parachute_deploy_progress > 0.5, "parachute canopy inflates smoothly")
	check(_game.pedestrian.parachute_canopy.scale.x > canopy_start_scale.x * 5.0, "canopy visibly expands during deployment")
	check(not _game.pedestrian.deploy_parachute(), "parachute cannot be deployed twice")
	await _seconds(2.8)
	check(_game.pedestrian.parachute_deployed and _game.pedestrian.velocity.y > -5.51, "open parachute limits the falling speed")
	check(_game.pedestrian.velocity.y < 0.0, "player transitions into a controlled descent")
	if is_instance_valid(_game.pedestrian.parachute_visual):
		_game.pedestrian.parachute_visual.queue_free()
	_game.pedestrian.parachute_visual = null
	_game.pedestrian.parachute_deployed = false
	_game.pedestrian.jumping = false
	_game.pedestrian.velocity = Vector3.ZERO
	_game.pedestrian.global_position = tower.to_global(Vector3(2.2, 300.75, 0.0))
	await _frames(8)
	_game.elevator_board_button.pressed.emit()
	await _frames(3)
	_game.elevator_lobby_button.pressed.emit()
	await _frames(225)
	check(not _game.in_elevator and _game.tower_floor == "lobby", "elevator returns the player to the lobby")
	_game.pedestrian.global_position = tower.to_global(Vector3(-20.0, 1.62, 0.0))
	await _frames(3)
	_game.milad_entry_button.pressed.emit()
	await _frames(45)
	check(not _game.inside_milad_lobby and not tower.interior.entrance_open, "player can leave the lobby and the doors close")
	_game._toggle_walk_mode()
	await _frames(3)
	check(_game.pedestrian == null and car.visible and car.player_controlled, "player can return to the car")
	check(not _game.controls.walk_mode and _game.camera.current, "driving camera and controls are restored")
	_game.camera.view_mode = ChaseCamera.ViewMode.DRIVER_EYES
	_game.toggle_view()
	check(_game.camera.view_mode == ChaseCamera.ViewMode.HOOD, "driving camera switches to hood view")
	_game.toggle_view()
	check(_game.camera.view_mode == ChaseCamera.ViewMode.CHASE, "driving camera switches to chase view")
	_game.toggle_view()
	check(_game.camera.view_mode == ChaseCamera.ViewMode.DRIVER_EYES, "driving camera returns to driver eye view")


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


## Full throttle with no steering reaches 1900 km/h and continues past the end of the road.
func _test_top_speed() -> void:
	print("top speed")
	var car: CarController = _game.car
	var road: RoadPath = _game.world.roads[0]
	car.teleport(_game.world.spawn_transform())
	var wraps := [0]
	var count := func() -> void: wraps[0] += 1
	car.wrapped.connect(count)
	Input.action_press("accelerate")
	var top := 0.0
	var frames := 0
	var worst := 0.0
	var seconds_to_top := -1.0
	var fastest_tick := 0.0
	var previous := car.global_position
	while wraps[0] == 0 and frames < 60 * 120:
		await _frames(1)
		frames += 1
		top = maxf(top, car.speed_kmh())
		if seconds_to_top < 0.0 and car.speed_kmh() >= 1899.0:
			seconds_to_top = frames / 60.0
		if wraps[0] == 0:
			fastest_tick = maxf(fastest_tick, car.global_position.distance_to(previous))
		previous = car.global_position
		worst = maxf(worst, absf(car.global_position.x))
	check(seconds_to_top > 0.0 and seconds_to_top < 35.0, "1900 km/h after %.1f s (top %.0f)" % [seconds_to_top, top])
	check(top <= 1900.5, "never faster than 1900 km/h")
	check(fastest_tick > 8.6 and fastest_tick < 9.0, "really covers %.0f m each second" % (fastest_tick * 60.0))
	check(Speedometer.MAX_KMH == 1900.0 and absf(_game.hud.speedometer.kmh - car.speed_kmh()) < 20.0, "gauge goes to 1900 and shows the speed")
	check(wraps[0] == 1 and car.global_position.z > -1000.0, "the end of the road continues from the start")
	check(worst < road.width * 0.5, "stays on the road (max %.2f m)" % worst)
	car.wrapped.disconnect(count)
	# Steering at top speed stays controllable.
	var lane := car.global_position.x
	Input.action_press("steer_right")
	await _seconds(0.4)
	Input.action_release("steer_right")
	check(car.global_position.x > lane + 1.0 and car.global_position.x < road.width * 0.5 + 1.0, "can change lane at top speed")
	Input.action_release("accelerate")
	Input.action_press("brake")
	frames = 0
	while car.speed > 0.0 and frames < 900:
		await _frames(1)
		frames += 1
	check(frames < 480, "brakes from top speed in %.1f s" % (frames / 60.0))
	_release_inputs()


func _test_features() -> void:
	print("inside view, sound, skid marks, hadith")
	var car: CarController = _game.car
	car.teleport(_game.world.spawn_transform())
	_game.skid_marks.clear()
	_game.camera.view_mode = ChaseCamera.ViewMode.CHASE
	_game.camera._apply_view_visibility()
	_touch(0, _center(_game.controls.view_button), true)
	_touch(0, _center(_game.controls.view_button), false)
	await _frames(5)
	check(Settings.cockpit_view and _game.camera.cockpit and _game.hud.cockpit.visible, "view button goes inside the car")
	check(not car.visual.visible, "outside body is hidden from the driver's seat")
	check(car.cockpit_interior.visible, "the 3D dashboard and steering wheel are visible in driver view")
	check(_game.camera.global_position.distance_to(car.global_position) < 2.5, "camera sits in the car")
	var gauge: Rect2 = _game.hud.speedometer.get_global_rect()
	var clear := true
	for button: TouchButton in [_game.controls.left, _game.controls.right, _game.controls.gas, _game.controls.brake]:
		var nearest := button.global_position + button.size * 0.5
		var gap := nearest.distance_to(nearest.clamp(gauge.position, gauge.end))
		clear = clear and gap > button.radius * 0.8
	check(clear, "dashboard gauge is clear of the driving buttons")
	Input.action_press("accelerate")
	await _seconds(4.0)
	var min_camera_offset := Vector3(INF, INF, INF)
	var max_camera_offset := Vector3(-INF, -INF, -INF)
	for frame in 30:
		await _frames(1)
		var camera_offset := _game.camera.global_position - car.global_position
		min_camera_offset = min_camera_offset.min(camera_offset)
		max_camera_offset = max_camera_offset.max(camera_offset)
	var camera_offset_range := max_camera_offset - min_camera_offset
	check(camera_offset_range.length() < 0.20, "driver camera vibration stays controlled (%.3f m)" % camera_offset_range.length())
	check(_game.camera.global_position.distance_to(car.global_position) < 2.5, "driver camera remains inside the moving car")
	check(_game.audio.engine_low.playing and _game.audio.engine_low.volume_db > -30.0, "engine sound plays")
	check(_game.audio.engine_high.pitch_scale > 0.6, "engine pitch follows the speed")
	check(_game.skid_marks.count == 0, "no skid marks while accelerating")
	Input.action_release("accelerate")
	Input.action_press("brake")
	await _seconds(0.6)
	check(_game.skid_marks.count > 10, "braking leaves %d skid marks" % _game.skid_marks.count)
	check(_game.audio.brake_player.volume_db > -30.0, "brake sound plays")
	_release_inputs()
	await _seconds(0.3)
	check(_game.audio.brake_player.volume_db < -50.0, "brake sound stops")
	if _game.world.city.bridges.size() > 0:
		var s: float = _game.world.city.bridges[0]
		car.teleport(Transform3D(Basis.IDENTITY, Vector3(7.5, 0.05, -(s - 120.0))))
		await _frames(5)
		check(_game.hud.hadith_panel.visible, "the hadith of the next bridge is shown")
	Settings.cockpit_view = false
	Settings.changed.emit()
	await _frames(3)
	check(car.visual.visible and not _game.hud.cockpit.visible, "back to the outside view")


func _test_return_to_menu() -> void:
	print("return")
	_game.set_paused(true)
	_game.pause_menu.menu_button.pressed.emit()
	await _frames(10)
	check(get_tree().current_scene.name == "MainMenu" and not get_tree().paused, "main menu button")
	var menu: Node = get_tree().current_scene
	menu.speedway_button.pressed.emit()
	await _frames(15)
	_game = get_tree().current_scene
	check(_game.name == "Game" and _game.world.speedway, "speedway button starts the empty 30 km route")
	_game.set_paused(true)
	_game.pause_menu.menu_button.pressed.emit()
	await _frames(10)
	menu = get_tree().current_scene
	menu.start_button.pressed.emit()
	await _frames(15)
	_game = get_tree().current_scene
	check(_game.name == "Game" and _game.world.city != null, "Tehran button starts the city route")
	check(not Input.is_action_pressed("accelerate"), "no stuck input after route changes")
