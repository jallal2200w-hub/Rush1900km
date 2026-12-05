class_name PedestrianController
extends CharacterBody3D
## Lightweight first-person walking mode for exploring the tower area.

const WALK_SPEED := 4.2
const GRAVITY := 18.0
const LOOK_SENSITIVITY := 0.0025

var look_pitch := 0.0
var look_yaw := 0.0
var view_camera: Camera3D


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
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()


func look_by(delta_position: Vector2) -> void:
	look_yaw -= delta_position.x * LOOK_SENSITIVITY
	look_pitch = clampf(look_pitch - delta_position.y * LOOK_SENSITIVITY, deg_to_rad(-75.0), deg_to_rad(75.0))
	rotation.y = look_yaw
	view_camera.rotation.x = look_pitch
