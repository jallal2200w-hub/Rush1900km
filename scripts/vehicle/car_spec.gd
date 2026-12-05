class_name CarSpec
extends Resource
## Driving behaviour of a vehicle. Independent from its appearance.

@export_group("Engine")
## (km/h, m/s²) points of the engine acceleration, linearly interpolated.
@export var acceleration_curve := PackedVector2Array([
	Vector2(0, 18), Vector2(165, 18), Vector2(300, 20), Vector2(600, 26),
	Vector2(1000, 31), Vector2(1400, 29), Vector2(1700, 23), Vector2(1900, 16)])
@export var top_speed_kmh := 1900.0
@export var reverse_acceleration := 4.0
@export var max_reverse_speed := 10.0

@export_group("Brakes and resistance")
@export var brake_deceleration := 90.0 ## m/s²
@export var rolling_resistance := 0.35
@export var coast_drag := 0.02 ## extra slowing per m/s when off the throttle

@export_group("Steering")
@export var wheelbase := 2.9
@export var steer_angle_low_speed := 32.0 ## degrees
@export var steer_angle_high_speed := 5.0 ## degrees
@export var high_speed := 60.0 ## m/s
@export var steer_rate := 3.2 ## full-lock units per second
@export var max_lateral_acceleration := 25.0
## On a straight road, the sideways speed (m/s) is limited to this at high speed.
@export var max_side_speed := 22.0


func engine_acceleration(kmh: float) -> float:
	for i in range(1, acceleration_curve.size()):
		var high := acceleration_curve[i]
		if kmh <= high.x:
			var low := acceleration_curve[i - 1]
			return lerpf(low.y, high.y, clampf((kmh - low.x) / (high.x - low.x), 0.0, 1.0))
	return acceleration_curve[acceleration_curve.size() - 1].y
