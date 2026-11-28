class_name AutoDriver
extends RefCounted
## Simple computer driver. Used by the automated tests and as a base for rivals later.

var lane: float = 6.0


func drive(session: DriveSession) -> DriveInput:
	var road := session.road_position()
	var v := session.car.speed
	var look_ahead := clampf(v * 0.4, 15.0, 90.0)
	var target := session.track.point_at(road.x + look_ahead, lane)
	var wanted := CarModel.yaw_from_forward((target - session.position).normalized())
	var error := angle_difference(session.yaw, wanted)
	var yaw_limit := minf(CarModel.MAX_YAW_RATE, CarModel.MAX_LATERAL_ACCEL / maxf(v, 1.0))
	# Turning rate needed to reach the target, as a share of what the car can do.
	var steer := clampf(-2.0 * v * error / (look_ahead * yaw_limit), -1.0, 1.0)
	var cruise := session.safe_turn_speed() * 0.9
	var braking := maxf(0.0, v * v - cruise * cruise) / (2.0 * CarModel.BRAKE_DECEL)
	var near_turn := session.track.distance_to_turn(road.x) < braking + 120.0
	if near_turn and v > cruise:
		return DriveInput.make(0.0, 1.0, steer)
	return DriveInput.make(0.0 if near_turn and v > cruise - 2.0 else 1.0, 0.0, steer)
