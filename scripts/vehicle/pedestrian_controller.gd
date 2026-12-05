class_name PedestrianController
extends CharacterBody3D
## Lightweight first-person walking mode for exploring the tower area.

const WALK_SPEED := 4.2
const GRAVITY := 18.0
const LOOK_SENSITIVITY := 0.0025

var look_pitch := 0.0
var look_yaw := 0.0
var view_camera: Camera3D
var jumping := false
var parachute_deployed := false
var parachute_visual: Node3D
var parachute_canopy: MeshInstance3D
var parachute_deploy_progress := 0.0
var camera_mode := 0
var _motion_clock := 0.0
var _camera_bump := 0.0


func _ready() -> void:
	name = "Pedestrian"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.88
	add_child(collider)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.34
	mesh.height = 1.75
	body.mesh = mesh
	body.position.y = 0.88
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.34, 0.62)
	body.material_override = material
	add_child(body)
	view_camera = Camera3D.new()
	view_camera.name = "WalkingCamera"
	view_camera.position = Vector3(0.0, 1.58, 0.0)
	view_camera.fov = 78.0
	view_camera.current = true
	add_child(view_camera)


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_action_strength("walk_right") - Input.get_action_strength("walk_left"),
		Input.get_action_strength("walk_back") - Input.get_action_strength("walk_forward")
	).limit_length()
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var direction := (right * input.x + forward * -input.y).normalized()
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	if is_on_floor() and not jumping:
		velocity.y = -0.5
	else:
		velocity.y -= (3.0 if parachute_deployed else GRAVITY) * delta
		if parachute_deployed:
			velocity.y = maxf(velocity.y, -5.5)
	var was_grounded := is_on_floor()
	var impact_speed := absf(velocity.y)
	move_and_slide()
	if not was_grounded and is_on_floor():
		_camera_bump = minf(impact_speed * 0.025, 0.24)
		jumping = false
		parachute_deployed = false
		if is_instance_valid(parachute_visual):
			parachute_visual.queue_free()
			parachute_visual = null
			parachute_canopy = null
			parachute_deploy_progress = 0.0
	if was_grounded and input.length() > 0.05:
		_motion_clock += delta * WALK_SPEED * 2.4
	elif jumping:
		_motion_clock += delta * (5.0 if parachute_deployed else 9.0)
	_camera_bump = move_toward(_camera_bump, 0.0, delta * 0.7)
	_update_camera_motion(delta, input)
	_update_parachute_visual(delta)


func cycle_camera() -> void:
	camera_mode = (camera_mode + 1) % 2
	_update_camera_pose()


func _update_camera_motion(delta: float, input: Vector2) -> void:
	if view_camera == null:
		return
	var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 0.0, 1.0)
	if camera_mode == 0:
		var bob := sin(_motion_clock * 2.0) * 0.035 * speed_ratio
		var sway := cos(_motion_clock) * 0.018 * speed_ratio
		view_camera.position = Vector3(sway, 1.58 + bob - _camera_bump, 0.0)
		var airborne_roll := sin(_motion_clock * 1.7) * (0.025 if jumping else 0.0)
		var parachute_sway := sin(_motion_clock * 0.8) * (0.035 if parachute_deployed else 0.0)
		view_camera.rotation.z = lerpf(view_camera.rotation.z, -input.x * 0.035 + airborne_roll, 1.0 - exp(-5.0 * delta))
		view_camera.rotation.y = lerpf(view_camera.rotation.y, parachute_sway, 1.0 - exp(-3.0 * delta))
		view_camera.fov = lerpf(view_camera.fov, 78.0 + (7.0 if jumping and not parachute_deployed else 5.0 if parachute_deployed else 0.0), 1.0 - exp(-4.0 * delta))
	else:
		_update_camera_pose()


func _update_parachute_visual(delta: float) -> void:
	if not parachute_deployed or not is_instance_valid(parachute_visual) or not is_instance_valid(parachute_canopy):
		return
	parachute_deploy_progress = minf(parachute_deploy_progress + delta * 1.8, 1.0)
	var inflate := 1.0 - pow(1.0 - parachute_deploy_progress, 3.0)
	parachute_canopy.scale = Vector3(2.5, 0.75, 1.35) * inflate
	var sway := sin(_motion_clock * 0.8) * 0.12
	parachute_visual.rotation.z = lerpf(parachute_visual.rotation.z, sway, 1.0 - exp(-2.5 * delta))
	parachute_visual.rotation.x = lerpf(parachute_visual.rotation.x, cos(_motion_clock * 0.55) * 0.045, 1.0 - exp(-2.0 * delta))


func _update_camera_pose() -> void:
	if view_camera == null:
		return
	if camera_mode == 0:
		view_camera.position = Vector3(0.0, 1.58, 0.0)
		view_camera.rotation.z = 0.0
	else:
		view_camera.position = Vector3(0.0, 2.15, 4.2)
		view_camera.look_at(to_global(Vector3(0.0, 1.15, -1.0)), Vector3.UP)


func jump_from_tower() -> bool:
	if jumping or not is_on_floor():
		return false
	jumping = true
	velocity = -global_transform.basis.z * 8.0 + Vector3.UP * 8.5
	return true


func deploy_parachute() -> bool:
	if not jumping or parachute_deployed:
		return false
	parachute_deployed = true
	velocity.y = maxf(velocity.y, -4.0)
	parachute_visual = Node3D.new()
	parachute_visual.name = "Parachute"
	add_child(parachute_visual)
	var canopy := MeshInstance3D.new()
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 1.0
	canopy_mesh.height = 1.0
	canopy.mesh = canopy_mesh
	canopy.scale = Vector3(0.08, 0.05, 0.08)
	canopy.position = Vector3(0.0, 3.0, 0.0)
	var canopy_material := StandardMaterial3D.new()
	canopy_material.albedo_color = Color(0.95, 0.16, 0.08)
	canopy_material.roughness = 0.75
	canopy.material_override = canopy_material
	parachute_visual.add_child(canopy)
	parachute_canopy = canopy
	parachute_deploy_progress = 0.0
	var harness := MeshInstance3D.new()
	var harness_mesh := BoxMesh.new()
	harness_mesh.size = Vector3(0.55, 0.65, 0.28)
	harness.mesh = harness_mesh
	harness.position = Vector3(0.0, 1.35, 0.0)
	var harness_material := StandardMaterial3D.new()
	harness_material.albedo_color = Color(0.12, 0.16, 0.22)
	harness.material_override = harness_material
	parachute_visual.add_child(harness)
	return true


func look_by(delta_position: Vector2) -> void:
	look_yaw -= delta_position.x * LOOK_SENSITIVITY
	look_pitch = clampf(look_pitch - delta_position.y * LOOK_SENSITIVITY, deg_to_rad(-75.0), deg_to_rad(75.0))
	rotation.y = look_yaw
	view_camera.rotation.x = look_pitch
