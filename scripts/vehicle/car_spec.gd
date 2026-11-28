class_name CarSpec
extends Resource
## Driving behaviour of a vehicle. Independent from its appearance.

@export_group("Engine")
@export var engine_acceleration := 9.0 ## m/s² from standstill.
@export var engine_speed_limit := 85.0 ## m/s where engine force reaches zero.
@export var reverse_acceleration := 4.0
@export var max_reverse_speed := 10.0

@export_group("Brakes and resistance")
@export var brake_deceleration := 18.0
@export var rolling_resistance := 0.35
@export var air_drag := 0.00012

@export_group("Steering")
@export var wheelbase := 2.9
@export var steer_angle_low_speed := 32.0 ## degrees
@export var steer_angle_high_speed := 5.0 ## degrees
@export var high_speed := 60.0 ## m/s
@export var steer_rate := 3.2 ## full-lock units per second
@export var max_lateral_acceleration := 15.0
