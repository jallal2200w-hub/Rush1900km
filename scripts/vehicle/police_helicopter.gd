class_name PoliceHelicopter
extends Node3D
## Procedural low-poly police helicopter that follows the player during a pursuit.

const TRIGGER_SPEED_KMH := 140.0
const TRIGGER_SECONDS := 2.5
const STOP_SPEED_KMH := 4.0
const STOP_SECONDS := 2.0
const DEPLOY_DELAY := 6.0
const FOLLOW_HEIGHT := 14.0
const FOLLOW_DISTANCE := 7.0

var car: CarController
var _fast_seconds := 0.0
var _stop_seconds := 0.0
var _deploy_seconds := 0.0
var _active := false
var _helicopter: Node3D
var _main_rotor: Node3D
var _tail_rotor: Node3D
var _search_light: SpotLight3D


func _process(delta: float) -> void:
	if not is_instance_valid(car):
		return
	if not _active:
		if car.speed_kmh() >= TRIGGER_SPEED_KMH:
			_fast_seconds += delta
		else:
			_fast_seconds = maxf(0.0, _fast_seconds - delta * 1.5)
		if _fast_seconds >= TRIGGER_SECONDS:
			_active = true
			_deploy_seconds = 0.0
			print("[CarRush] helicopter pursuit requested")
		return

	if car.speed_kmh() <= STOP_SPEED_KMH:
		_stop_seconds += delta
	else:
		_stop_seconds = 0.0
	if _stop_seconds >= STOP_SECONDS:
		_end_pursuit()
		return

	_deploy_seconds += delta
	if _helicopter == null and _deploy_seconds >= DEPLOY_DELAY:
		_build_helicopter()
	if _helicopter:
		_follow_helicopter(delta)


func _end_pursuit() -> void:
	_active = false
	_fast_seconds = 0.0
	_stop_seconds = 0.0
	_deploy_seconds = 0.0
	if _helicopter:
		_helicopter.visible = false
	print("[CarRush] helicopter pursuit ended")


func _build_helicopter() -> void:
	_helicopter = Node3D.new()
	_helicopter.name = "PoliceHelicopter"
	add_child(_helicopter)

	var body := _material(Color(0.055, 0.12, 0.19), 0.55)
	var glass := _material(Color(0.015, 0.12, 0.19), 0.25)
	var metal := _material(Color(0.28, 0.34, 0.39), 0.8)
	var rotor := _material(Color(0.035, 0.045, 0.055), 0.35)
	var red := _material(Color(1.0, 0.02, 0.015), 0.1)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.01, 0.005)
	red.emission_energy_multiplier = 2.5
	var blue := _material(Color(0.015, 0.12, 1.0), 0.1)
	blue.emission_enabled = true
	blue.emission = Color(0.01, 0.1, 1.0)
	blue.emission_energy_multiplier = 2.5

	# Fuselage, cockpit, tail boom and tail fin.
	_sphere(_helicopter, 0.82, Vector3(0, 0.0, 0.0), body, Vector3(1.0, 0.88, 1.65))
	_sphere(_helicopter, 0.61, Vector3(0, 0.12, -0.83), glass, Vector3(1.0, 0.82, 0.92))
	_box(_helicopter, Vector3(0.12, 0.1, 2.8), Vector3(0, 0.1, 2.05), metal)
	_box(_helicopter, Vector3(0.12, 0.78, 0.55), Vector3(0, 0.35, 3.25), body)
	# Landing skids.
	_box(_helicopter, Vector3(2.0, 0.09, 0.12), Vector3(0, -0.72, 0.1), metal)
	_box(_helicopter, Vector3(0.1, 0.08, 1.5), Vector3(-0.88, -0.72, 0.0), metal)
	_box(_helicopter, Vector3(0.1, 0.08, 1.5), Vector3(0.88, -0.72, 0.0), metal)
	_box(_helicopter, Vector3(0.24, 0.12, 0.24), Vector3(0, 0.88, 0), metal)

	# Main rotor and tail rotor are separate moving nodes.
	_main_rotor = Node3D.new()
	_main_rotor.name = "MainRotor"
	_main_rotor.position = Vector3(0, 0.98, 0)
	_helicopter.add_child(_main_rotor)
	_box(_main_rotor, Vector3(8.0, 0.07, 0.22), Vector3.ZERO, rotor)
	_box(_main_rotor, Vector3(0.22, 0.07, 8.0), Vector3.ZERO, rotor)
	_tail_rotor = Node3D.new()
	_tail_rotor.name = "TailRotor"
	_tail_rotor.position = Vector3(0, 0.38, 3.38)
	_helicopter.add_child(_tail_rotor)
	_box(_tail_rotor, Vector3(1.35, 0.09, 0.12), Vector3.ZERO, rotor)
	_box(_tail_rotor, Vector3(0.12, 0.09, 1.35), Vector3.ZERO, rotor)

	# Red/blue police beacons and a downward search light.
	_box(_helicopter, Vector3(0.16, 0.14, 0.16), Vector3(-0.72, 0.42, 0.0), red)
	_box(_helicopter, Vector3(0.16, 0.14, 0.16), Vector3(0.72, 0.42, 0.0), blue)
	_search_light = SpotLight3D.new()
	_search_light.name = "SearchLight"
	_search_light.position = Vector3(0, -0.45, -0.2)
	_search_light.rotation.x = PI * 0.5
	_search_light.light_color = Color(0.78, 0.88, 1.0)
	_search_light.light_energy = 1.8
	_search_light.spot_range = 28.0
	_search_light.spot_angle = 32.0
	_search_light.shadow_enabled = false
	_helicopter.add_child(_search_light)
	_follow_helicopter(0.0)
	print("[CarRush] police helicopter deployed")


func _follow_helicopter(delta: float) -> void:
	if _helicopter == null or not is_instance_valid(car):
		return
	var forward := car.forward_direction()
	var target := car.global_position - forward * FOLLOW_DISTANCE + Vector3.UP * FOLLOW_HEIGHT
	if delta > 0.0:
		_helicopter.global_position = _helicopter.global_position.lerp(target, 1.0 - exp(-1.8 * delta))
	else:
		_helicopter.global_position = target
	_helicopter.look_at(_helicopter.global_position + forward, Vector3.UP)
	_main_rotor.rotate_y(delta * 28.0)
	_tail_rotor.rotate_z(delta * 35.0)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material, scale: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.scale = scale
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.32
	return material
