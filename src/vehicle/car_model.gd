class_name CarModel
extends RefCounted
## Arcade drivetrain and steering model. Pure logic: no nodes, so it is testable
## headlessly and can be shared by the player, AI rivals and network players.

enum Gear { DRIVE, REVERSE }

const MAX_SPEED_KMH := 1100.0
const MAX_SPEED := MAX_SPEED_KMH / 3.6  ## m/s
const MAX_REVERSE_SPEED := 40.0 / 3.6  ## m/s
const REVERSE_ACCEL := 8.0
const BRAKE_DECEL := 70.0  ## m/s²
const MAX_LATERAL_ACCEL := 60.0  ## m/s², limits turning at high speed
const MAX_YAW_RATE := 1.6  ## rad/s
const FULL_STEER_SPEED := 12.0  ## m/s needed for full steering authority
const STEER_RESPONSE := 6.0  ## steering units per second
const GEAR_CHANGE_SPEED := 1.5  ## m/s, gear can only change below this

## Engine acceleration as (km/h, m/s²) points, linearly interpolated.
const ACCEL_CURVE: Array[Vector2] = [
	Vector2(0.0, 18.0), Vector2(165.0, 16.0), Vector2(250.0, 14.0), Vector2(400.0, 13.0),
	Vector2(700.0, 12.0), Vector2(1000.0, 10.0), Vector2(1100.0, 8.0),
]

var speed: float = 0.0  ## signed m/s along the car's forward axis
var steer: float = 0.0  ## smoothed steering, -1..1
var gear: Gear = Gear.DRIVE


func speed_kmh() -> float:
	return absf(speed) * 3.6


static func engine_accel(kmh: float) -> float:
	if kmh <= ACCEL_CURVE[0].x:
		return ACCEL_CURVE[0].y
	for i in range(1, ACCEL_CURVE.size()):
		var high: Vector2 = ACCEL_CURVE[i]
		if kmh <= high.x:
			var low: Vector2 = ACCEL_CURVE[i - 1]
			return lerpf(low.y, high.y, (kmh - low.x) / (high.x - low.x))
	return ACCEL_CURVE[ACCEL_CURVE.size() - 1].y


## Deceleration when neither pedal is pressed.
static func coast_decel(abs_speed: float) -> float:
	return 2.0 + 0.02 * abs_speed


## Unit heading on the ground plane (x, z) for a yaw angle. Yaw 0 faces -Z.
static func forward_from_yaw(yaw: float) -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


static func yaw_from_forward(direction: Vector2) -> float:
	return atan2(-direction.x, -direction.y)


func step(input: DriveInput, delta: float) -> void:
	steer = move_toward(steer, input.steer, STEER_RESPONSE * delta)
	var direction := 1.0 if gear == Gear.DRIVE else -1.0
	var along := speed * direction  # speed measured in the selected gear's direction
	if input.brake > 0.0:
		speed = move_toward(speed, 0.0, BRAKE_DECEL * input.brake * delta)
	elif input.throttle > 0.0 and along > -0.01:
		var limit := MAX_SPEED if gear == Gear.DRIVE else MAX_REVERSE_SPEED
		var accel := engine_accel(speed_kmh()) if gear == Gear.DRIVE else REVERSE_ACCEL
		speed = minf(along + accel * input.throttle * delta, limit) * direction
	else:
		speed = move_toward(speed, 0.0, coast_decel(absf(speed)) * delta)


## Current turning rate in rad/s. Positive yaw turns left.
func yaw_rate() -> float:
	var v := absf(speed)
	if v < 0.05:
		return 0.0
	var limit := minf(MAX_YAW_RATE, MAX_LATERAL_ACCEL / v)
	var authority := clampf(v / FULL_STEER_SPEED, 0.0, 1.0)
	return -steer * limit * authority * signf(speed)


## Switches between forward and reverse. Refused while the car is still moving.
func toggle_gear() -> bool:
	if absf(speed) > GEAR_CHANGE_SPEED:
		return false
	speed = 0.0
	gear = Gear.REVERSE if gear == Gear.DRIVE else Gear.DRIVE
	return true
