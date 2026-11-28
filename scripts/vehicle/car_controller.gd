class_name CarController
extends CharacterBody3D
## Arcade driving model. The car drives towards its local -Z axis.

const GRAVITY := 20.0

@export var spec: CarSpec
@export var appearance: CarAppearance
## When false the car ignores the input actions (used by the menu showroom).
@export var player_controlled := true

## Signed forward speed in m/s (negative while reversing).
var speed := 0.0
## Current steering wheel position, -1 (left) .. 1 (right).
var steering := 0.0
var braking := false
## Total distance driven in metres.
var distance_driven := 0.0

var _last_acceleration := 0.0
var _yaw_rate := 0.0

@onready var visual: CarVisual = $Visual


func _ready() -> void:
	if spec == null:
		spec = CarSpec.new()
	visual.build(appearance if appearance else CarAppearance.new())


func speed_kmh() -> float:
	return absf(speed) * 3.6


func forward_direction() -> Vector3:
	return -global_transform.basis.z


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var brake := 0.0
	var steer_input := 0.0
	if player_controlled:
		throttle = Input.get_action_strength("accelerate")
		brake = Input.get_action_strength("brake")
		steer_input = Input.get_axis("steer_left", "steer_right")

	var previous_speed := speed
	_update_speed(throttle, brake, delta)
	_update_steering(steer_input, delta)
	_last_acceleration = (speed - previous_speed) / delta

	var forward := forward_direction()
	var vertical := -0.5 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity = Vector3(forward.x * speed, vertical, forward.z * speed)
	var before := global_position
	move_and_slide()
	_handle_walls(delta)
	distance_driven += Vector2(global_position.x - before.x, global_position.z - before.z).length()


func _update_speed(throttle: float, brake: float, delta: float) -> void:
	braking = false
	if brake > 0.0:
		if speed > 0.3:
			braking = true
			speed = maxf(speed - spec.brake_deceleration * brake * delta, 0.0)
		else:
			speed = maxf(speed - spec.reverse_acceleration * brake * delta, -spec.max_reverse_speed)
	elif throttle > 0.0:
		if speed < -0.3:
			braking = true
			speed = minf(speed + spec.brake_deceleration * throttle * delta, 0.0)
		else:
			var ratio := clampf(speed / spec.engine_speed_limit, 0.0, 1.0)
			speed += spec.engine_acceleration * (1.0 - ratio * ratio) * throttle * delta
	var resistance := spec.air_drag * speed * speed
	if throttle == 0.0 and brake == 0.0:
		resistance += spec.rolling_resistance + 0.6
	else:
		resistance += spec.rolling_resistance
	speed = move_toward(speed, 0.0, resistance * delta)


func _update_steering(steer_input: float, delta: float) -> void:
	var rate := spec.steer_rate * Settings.steering_sensitivity
	if is_zero_approx(steer_input):
		rate *= 1.8
	steering = move_toward(steering, steer_input, rate * delta)
	var angle := deg_to_rad(current_steer_degrees())
	_yaw_rate = speed / spec.wheelbase * tan(angle)
	if absf(speed) > 1.0:
		var limit := spec.max_lateral_acceleration / absf(speed)
		_yaw_rate = clampf(_yaw_rate, -limit, limit)
	rotate_y(-_yaw_rate * delta)


## Front wheel angle in degrees, positive to the right.
func current_steer_degrees() -> float:
	var weight := clampf(absf(speed) / spec.high_speed, 0.0, 1.0)
	return steering * lerpf(spec.steer_angle_low_speed, spec.steer_angle_high_speed, sqrt(weight))


## Slides along barriers: shallow hits turn the car parallel, head-on hits stop it.
func _handle_walls(delta: float) -> void:
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		if absf(normal.y) > 0.5:
			continue
		normal.y = 0.0
		normal = normal.normalized()
		var direction := forward_direction() * (1.0 if speed >= 0.0 else -1.0)
		direction.y = 0.0
		direction = direction.normalized()
		var into := -direction.dot(normal)
		if into <= 0.02:
			continue
		var tangent := direction + normal * into
		if tangent.length() > 0.2:
			var turn := direction.signed_angle_to(tangent.normalized(), Vector3.UP)
			rotate_y(turn * minf(1.0, 10.0 * delta))
		speed *= maxf(0.0, 1.0 - into * into * 0.85)
		break


## Places the car at [target] and stops it.
func teleport(target: Transform3D) -> void:
	global_transform = target
	velocity = Vector3.ZERO
	speed = 0.0
	steering = 0.0
	braking = false
	reset_physics_interpolation()


func _process(delta: float) -> void:
	visual.animate(delta, speed, deg_to_rad(current_steer_degrees()), braking,
		_yaw_rate * speed, _last_acceleration)
