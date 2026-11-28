extends SceneTree
## Logic tests. Run: godot --headless --path . --script res://tests/run_tests.gd

const TestCase := preload("res://tests/test_case.gd")
const DT := 1.0 / 60.0

var t := TestCase.new()


func _initialize() -> void:
	_test_speed_stages()
	_test_car_model()
	_test_track()
	_test_obstacles()
	_test_laps()
	_test_session()
	_test_full_lap()
	_test_text_and_settings()
	quit(t.finish("Logic tests"))


func _test_speed_stages() -> void:
	print("Speed stages")
	var cases := [[0.0, 1], [164.9, 1], [165.0, 2], [199.9, 2], [200.0, 3], [250.0, 4],
		[300.0, 5], [399.9, 5], [400.0, 6], [1100.0, 6]]
	for case: Array in cases:
		t.check(SpeedStages.stage_for(case[0]) == case[1], "%.1f km/h is stage %d" % case)
	t.near(SpeedStages.dial_fraction(0.0), 0.0, 0.001, "dial starts at 0")
	t.near(SpeedStages.dial_fraction(1100.0), 1.0, 0.001, "dial ends at 1100")
	var previous := -1.0
	var rising := true
	for kmh in 1101:
		var fraction := SpeedStages.dial_fraction(kmh)
		rising = rising and fraction > previous
		previous = fraction
	t.check(rising, "needle moves continuously upwards")


func _test_car_model() -> void:
	print("Car model")
	var car := CarModel.new()
	var gas := DriveInput.make(1.0)
	var seconds := 0.0
	var metres := 0.0
	while car.speed_kmh() < 1099.9 and seconds < 90.0:
		car.step(gas, DT)
		metres += car.speed * DT
		seconds += DT
	print("  info  0-1100 km/h: %.1f s, %.0f m" % [seconds, metres])
	t.check(car.speed_kmh() >= 1099.9 and seconds < 35.0, "reaches 1100 km/h within 35 s")
	t.check(metres < 6000.0, "top speed fits on one straight")
	for i in 600:
		car.step(gas, DT)
	t.near(car.speed_kmh(), 1100.0, 0.01, "never exceeds 1100 km/h")
	t.check(not car.toggle_gear(), "gear change refused at speed")
	for i in 600:
		car.step(DriveInput.make(0.0, 1.0), DT)
	t.near(car.speed, 0.0, 0.001, "brake stops the car without reversing")
	t.check(car.toggle_gear() and car.gear == CarModel.Gear.REVERSE, "reverse can be selected at rest")
	for i in 600:
		car.step(gas, DT)
	t.near(car.speed, -CarModel.MAX_REVERSE_SPEED, 0.001, "reverse is limited to 40 km/h")
	car.speed = 20.0
	car.gear = CarModel.Gear.DRIVE
	car.steer = 1.0
	t.check(car.yaw_rate() < 0.0, "steering right turns clockwise")
	car.speed = -5.0
	t.check(car.yaw_rate() > 0.0, "steering is mirrored in reverse")
	car.speed = 0.0
	t.near(car.yaw_rate(), 0.0, 0.0001, "no turning while stopped")
	car.speed = CarModel.MAX_SPEED
	t.check(absf(car.yaw_rate()) * car.speed <= CarModel.MAX_LATERAL_ACCEL + 0.01, "turning is limited at top speed")


func _test_track() -> void:
	print("Track")
	var track := StadiumTrack.new()
	var worst := 0.0
	var worst_gap := 0.0
	var s := 0.0
	while s < track.length():
		for lateral: float in [-18.0, 0.0, 18.0]:
			var back := track.project(track.point_at(s, lateral))
			worst = maxf(worst, absf(wrapf(back.x - s, -track.length() * 0.5, track.length() * 0.5)))
			worst = maxf(worst, absf(back.y - lateral))
		worst_gap = maxf(worst_gap, track.point_at(s).distance_to(track.point_at(s + 5.0)))
		s += 7.0
	t.check(worst < 0.05, "point_at and project agree", "error %f" % worst)
	t.check(worst_gap < 5.05, "centre line is continuous", "gap %f" % worst_gap)
	var ahead := track.point_at(100.0) + track.tangent_at(100.0)
	t.check(ahead.distance_to(track.point_at(101.0)) < 0.01, "tangent points forward")
	t.near(track.distance_to_turn(6000.0), 1000.0, 0.5, "distance to the first turn")
	t.check(track.is_turn(7500.0) and not track.is_turn(100.0), "turn detection")


func _test_obstacles() -> void:
	print("Obstacles")
	var track := StadiumTrack.new()
	var field := ObstacleField.new()
	field.add(track, 100.0, 0.0, ObstacleField.Kind.CONE)
	var hits := field.collide(track.point_at(98.0), track.point_at(103.1), 1.3)
	t.check(hits.size() == 1, "hit detected between two ticks at top speed")
	t.check(field.collide(track.point_at(98.0), track.point_at(103.1), 1.3).is_empty(), "an obstacle is hit once")
	field.reset()
	t.check(field.collide(track.point_at(60.0), track.point_at(160.0), 1.3).size() == 1, "long sweep does not tunnel")
	field.reset()
	t.check(field.collide(track.point_at(60.0, 6.0), track.point_at(160.0, 6.0), 1.3).is_empty(), "free lane stays free")
	var layout := ObstacleField.create_default(track)
	var clear := true
	for i in layout.positions.size():
		var lateral := track.project(layout.positions[i]).y
		for corridor: float in [-6.0, 6.0]:
			clear = clear and absf(lateral - corridor) > float(ObstacleField.RADIUS[layout.kinds[i]]) + 1.3
	t.check(layout.positions.size() > 30 and clear, "default layout leaves both corridors open")


func _test_laps() -> void:
	print("Laps")
	var laps := LapTracker.new(1000.0, 10.0)
	t.check(not laps.update(995.0, 1.0), "reversing over the line is not a lap")
	t.check(not laps.update(10.0, 1.0), "returning over the line is not a lap")
	var completed := 0
	for s in range(110, 2111, 100):
		completed += int(laps.update(fposmod(s, 1000.0), 1.0))
	t.check(completed == 2 and laps.laps == 2, "two forward laps are counted")
	t.check(laps.best_lap_time > 0.0 and laps.best_lap_time <= laps.last_lap_time, "best lap is kept")


func _test_session() -> void:
	print("Driving session")
	var session := DriveSession.new(0.0, false)
	session.obstacles.active.fill(false)
	session.car.speed = 80.0
	session.yaw -= 0.5  # aim at the right-hand wall
	var hits := [0]
	session.wall_hit.connect(func(_strength: float) -> void: hits[0] += 1)
	var inside := true
	for i in 300:
		session.step(DriveInput.make(1.0), DT)
		inside = inside and absf(session.road_position().y) <= session.track.half_width - 1.15
	t.check(inside and hits[0] > 0, "walls keep the car on the road")
	t.check(session.car.speed > 10.0, "a glancing wall hit does not trap the car")

	session = DriveSession.new(0.0, false)
	session.obstacles.active.fill(false)
	session.position = session.track.point_at(100.0, 18.0)
	session.yaw = CarModel.yaw_from_forward(Vector2(1.0, 0.0))
	session.car.speed = 30.0
	for i in 60:
		session.step(DriveInput.make(1.0), DT)
	t.near(session.car.speed, 0.0, 1.0, "head-on wall hit stops the car")
	session.car.speed = 0.0
	session.car.toggle_gear()
	for i in 90:
		session.step(DriveInput.make(1.0), DT)
	t.check(session.road_position().y < 15.0, "reverse frees the car from a wall")

	session = DriveSession.new(0.0, false)
	session.car.speed = 80.0
	session.position = session.track.point_at(210.0, -12.0)
	var struck := [0]
	session.obstacle_hit.connect(func(_index: int) -> void: struck[0] += 1)
	for i in 30:
		session.step(DriveInput.make(), DT)
	t.check(struck[0] == 1 and session.car.speed < 70.0, "hitting a cone slows the car")

	session = DriveSession.new(0.0, true)
	session.obstacles.active.fill(false)
	session.position = session.track.point_at(6950.0)
	session.car.speed = 150.0
	var widest := 0.0
	for i in 600:
		session.step(DriveInput.make(0.4), DT)
		session.car.speed = 150.0
		widest = maxf(widest, absf(session.road_position().y))
	t.check(widest < 15.0, "steering assist follows the turn", "widest %f" % widest)

	session = DriveSession.new()
	session.position = session.track.point_at(6500.0)
	session.car.speed = CarModel.MAX_SPEED
	t.check(session.should_brake_for_turn(), "brake warning before a turn")
	session.yaw += PI
	t.check(session.is_wrong_way(), "wrong-way detection")


func _test_full_lap() -> void:
	print("Full lap with the computer driver")
	var session := DriveSession.new(0.0, false)
	var bot := AutoDriver.new()
	var counts := {"wall": 0, "obstacle": 0}
	session.wall_hit.connect(func(_strength: float) -> void: counts["wall"] += 1)
	session.obstacle_hit.connect(func(_index: int) -> void: counts["obstacle"] += 1)
	var top := 0.0
	var ticks := 0
	while session.laps.laps < 1 and ticks < 60 * 300:
		session.step(bot.drive(session), DT)
		top = maxf(top, session.car.speed_kmh())
		ticks += 1
	print("  info  lap %.1f s, top %.0f km/h, wall hits %d, obstacle hits %d" % [
		session.laps.last_lap_time, top, counts["wall"], counts["obstacle"]])
	t.check(session.laps.laps == 1, "completes a lap")
	t.check(top > 1000.0, "passes 1000 km/h during the lap")
	t.check(counts["wall"] == 0 and counts["obstacle"] == 0, "drives the lap cleanly")


func _test_text_and_settings() -> void:
	print("Persian text and saved settings")
	t.check(PersianText.number(1100) == "۱۱۰۰", "Persian digits")
	t.check(PersianText.time(83.46) == "۱:۲۳٫۴", "lap time format", PersianText.time(83.46))
	var path := "user://test_settings.cfg"
	var settings := GameSettings.new(path)
	settings.steering_assist = false
	settings.best_lap = 91.5
	t.check(settings.save() == OK, "settings saved")
	var loaded := GameSettings.new(path)
	t.check(not loaded.steering_assist and is_equal_approx(loaded.best_lap, 91.5), "settings restored")
	DirAccess.remove_absolute(path)
