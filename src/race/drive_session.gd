class_name DriveSession
extends RefCounted
## The whole driving simulation for one car: movement, road walls, obstacles and laps.
## It has no nodes; the 3D scene only displays its state. Works fully offline.

signal obstacle_hit(index: int)
signal wall_hit(strength: float)
signal lap_completed(time: float, is_best: bool)

const START_S := 10.0
const CAR_HALF_WIDTH := 1.2
const CAR_RADIUS := 1.3
const HEAD_ON_IMPACT := 0.85

var track: StadiumTrack
var car := CarModel.new()
var obstacles: ObstacleField
var laps: LapTracker
var position: Vector2
var yaw: float = 0.0
var steering_assist: bool = true


func _init(best_lap: float = 0.0, p_assist: bool = true) -> void:
	track = StadiumTrack.new()
	obstacles = ObstacleField.create_default(track)
	laps = LapTracker.new(track.length(), START_S, best_lap)
	position = track.point_at(START_S)
	yaw = CarModel.yaw_from_forward(track.tangent_at(START_S))
	steering_assist = p_assist


func forward() -> Vector2:
	return CarModel.forward_from_yaw(yaw)


func road_position() -> Vector2:
	return track.project(position)


func is_wrong_way() -> bool:
	return forward().dot(track.tangent_at(road_position().x)) < -0.3


## Highest speed (m/s) at which the car can follow a turn.
func safe_turn_speed() -> float:
	return sqrt(CarModel.MAX_LATERAL_ACCEL * track.radius)


func should_brake_for_turn() -> bool:
	var v := car.speed
	var safe := safe_turn_speed()
	if v <= safe:
		return false
	var braking := (v * v - safe * safe) / (2.0 * CarModel.BRAKE_DECEL)
	return track.distance_to_turn(road_position().x) < braking + v * 1.5


func step(input: DriveInput, delta: float) -> void:
	car.step(input, delta)
	yaw = wrapf(yaw + car.yaw_rate() * delta, -PI, PI)
	if steering_assist and absf(input.steer) < 0.05:
		_assist(delta)
	var previous := position
	position += forward() * car.speed * delta
	_constrain_to_road()
	for index in obstacles.collide(previous, position, CAR_RADIUS):
		car.speed *= float(ObstacleField.SPEED_KEPT[obstacles.kinds[index]])
		obstacle_hit.emit(index)
	if laps.update(road_position().x, delta):
		obstacles.reset()
		lap_completed.emit(laps.last_lap_time, is_equal_approx(laps.last_lap_time, laps.best_lap_time))


## Gently aligns the car with the road while the player is not steering.
func _assist(delta: float) -> void:
	if car.speed < 1.0:
		return
	# Heading of the road halfway along this tick's movement. Looking further ahead
	# would make the car cut slowly into the inside wall of a long turn.
	var tangent := track.tangent_at(road_position().x + car.speed * delta * 0.5)
	if forward().dot(tangent) < 0.3:
		return
	var rate := minf(CarModel.MAX_YAW_RATE, CarModel.MAX_LATERAL_ACCEL / car.speed)
	yaw = rotate_toward(yaw, CarModel.yaw_from_forward(tangent), rate * delta)


func _constrain_to_road() -> void:
	var road := road_position()
	var limit := track.half_width - CAR_HALF_WIDTH
	if absf(road.y) <= limit:
		return
	var side := signf(road.y)
	var right := StadiumTrack.right_of(track.tangent_at(road.x))
	position -= right * (road.y - side * limit)
	if is_zero_approx(car.speed):
		return
	var normal := -right * side  # points back onto the road
	var motion := forward() * signf(car.speed)
	var impact := maxf(0.0, -motion.dot(normal))
	if impact <= 0.001:
		return
	if impact > HEAD_ON_IMPACT:
		car.speed = 0.0
	else:
		var slid := (motion - normal * motion.dot(normal)).normalized()
		var deflected := (slid + normal * 0.04).normalized()
		yaw = CarModel.yaw_from_forward(deflected * signf(car.speed))
		car.speed *= 1.0 - 0.6 * impact
	if impact > 0.03:
		wall_hit.emit(impact)
