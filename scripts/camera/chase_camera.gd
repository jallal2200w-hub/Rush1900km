class_name ChaseCamera
extends Camera3D
## Third-person camera that follows behind the car.

const BASE_DISTANCE := 6.4
const BASE_HEIGHT := 2.45
## Physics layer of solid scenery that must not hide the car.
const OCCLUDER_MASK := 1
enum ViewMode { DRIVER_EYES, HOOD, CHASE }

var target: CarController
var view_mode: ViewMode = ViewMode.DRIVER_EYES
var _motion_time := 0.0
## True for the view from the driver's seat.
var cockpit := false:
	set(value):
		cockpit = value
		view_mode = ViewMode.DRIVER_EYES if value else ViewMode.CHASE
		_apply_view_visibility()
var _heading := Vector3.FORWARD


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 1.0  # a larger near plane keeps distant surfaces from flickering
	far = 22000.0  # Milad Tower and the mountains are kilometres away
	fov = 66.0


func follow(car: CarController) -> void:
	target = car
	_apply_view_visibility()
	snap()


func cycle_view() -> void:
	var next_mode := (int(view_mode) + 1) % 3 as ViewMode
	cockpit = next_mode == ViewMode.DRIVER_EYES
	view_mode = next_mode
	_apply_view_visibility()
	snap()


func _apply_view_visibility() -> void:
	var eyes := view_mode == ViewMode.DRIVER_EYES
	near = 0.5 if eyes else 1.0
	if target and is_instance_valid(target.cockpit_interior):
		target.visual.visible = not eyes
		target.cockpit_interior.visible = eyes


## Moves instantly behind the car (after spawning or resetting).
func snap() -> void:
	if target == null:
		return
	_heading = _flat(-target.global_transform.basis.z)
	_place(target.global_transform.origin)


func _process(delta: float) -> void:
	if target == null:
		return
	var car := target.get_global_transform_interpolated()
	var wanted := _flat(-car.basis.z)
	var angle := _heading.signed_angle_to(wanted, Vector3.UP)
	_heading = _heading.rotated(Vector3.UP, angle * (1.0 - exp(-6.0 * delta))).normalized()
	_motion_time += delta * (2.0 + absf(target.speed) * 0.035)
	var rush := clampf(absf(target.speed) / 75.0, 0.0, 1.0)
	var blur := clampf((absf(target.speed) - 75.0) / 450.0, 0.0, 1.0)
	fov = lerpf(fov, 66.0 + 14.0 * rush + 14.0 * blur, 1.0 - exp(-3.0 * delta))
	_place(car.origin)


func _place(origin: Vector3) -> void:
	# Subtle deterministic vibration adds road feel without per-frame random jitter.
	var speed_ratio := clampf(absf(target.speed) / (1900.0 / 3.6), 0.0, 1.0)
	var vibration := 0.0035 * speed_ratio
	var jolt := Vector3(
		sin(_motion_time * 8.0) * vibration,
		sin(_motion_time * 11.0 + 0.7) * vibration * 0.55,
		0.0
	)
	if view_mode == ViewMode.DRIVER_EYES:
		var accel_shake := clampf(absf(target._last_acceleration) / 32.0, 0.0, 1.0) * 0.018
		var lateral := clampf(absf(target._yaw_rate * target.speed) / 18.0, 0.0, 1.0)
		var bob := Vector3(sin(_motion_time * 0.5) * accel_shake, sin(_motion_time) * (0.008 + lateral * 0.012), 0.0)
		var eye := origin + Vector3.UP * 1.52 + _heading * 0.22 + jolt + bob
		global_position = eye
		look_at(eye + _heading * 30.0 + Vector3.DOWN * 0.9, Vector3.UP)
		return
	if view_mode == ViewMode.HOOD:
		var hood := origin + Vector3.UP * 1.22 + _heading * 1.45 + jolt
		global_position = hood
		look_at(hood + _heading * 35.0 + Vector3.DOWN * 0.35, Vector3.UP)
		return
	var scale_factor := Settings.camera_distance
	var focus := origin + Vector3.UP * 1.15
	var wanted := origin - _heading * BASE_DISTANCE * scale_factor + Vector3.UP * BASE_HEIGHT * scale_factor
	if is_inside_tree():
		var query := PhysicsRayQueryParameters3D.create(focus, wanted, OCCLUDER_MASK)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			wanted = hit.position + hit.normal * 0.35
	global_position = wanted + jolt
	look_at(focus + _heading * 3.5, Vector3.UP)


static func _flat(direction: Vector3) -> Vector3:
	direction.y = 0.0
	return direction.normalized() if direction.length() > 0.001 else Vector3.FORWARD
