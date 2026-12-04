class_name JetPursuit
extends Node3D
## Procedural fighter jet that makes a visible high-speed pass above the player.

const TRIGGER_SPEED_KMH := 180.0
const TRIGGER_SECONDS := 3.0
const ALTITUDE := 34.0
const LEAD_DISTANCE := 58.0

var car: CarController
var _fast_seconds := 0.0
var _active := false
var _jet: Node3D
var _engine_glow: OmniLight3D
var _elapsed := 0.0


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
			_elapsed = 0.0
			_build_jet()
			print("[CarRush] fighter jet flyover started")
		return

	if car.speed_kmh() < 60.0:
		_active = false
		_fast_seconds = 0.0
		if _jet:
			_jet.visible = false
		return

	_elapsed += delta
	_update_jet(delta)


func _build_jet() -> void:
	_jet = Node3D.new()
	_jet.name = "TehranFighterJet"
	add_child(_jet)

	var fuselage := _mat(Color(0.34, 0.39, 0.43), 0.72)
	var wing_mat := _mat(Color(0.23, 0.28, 0.32), 0.68)
	var canopy := _mat(Color(0.025, 0.13, 0.2), 0.35)
	var dark := _mat(Color(0.045, 0.055, 0.065), 0.4)
	var glow := _mat(Color(1.0, 0.24, 0.035), 0.1)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.12, 0.015)
	glow.emission_energy_multiplier = 3.0

	# Nose points along local -Z.
	_sphere(_jet, 0.42, Vector3(0, 0, -1.5), fuselage, Vector3(0.8, 0.7, 2.8))
	_box(_jet, Vector3(0.72, 0.58, 3.5), Vector3(0, 0, 0.1), fuselage)
	_sphere(_jet, 0.42, Vector3(0, 0.08, -0.65), canopy, Vector3(0.78, 0.52, 1.05))

	# Swept wings and twin tail fins.
	_box(_jet, Vector3(8.4, 0.16, 1.65), Vector3(0, -0.08, 0.25), wing_mat)
	_box(_jet, Vector3(3.4, 0.13, 1.0), Vector3(0, -0.02, 1.45), wing_mat)
	_box(_jet, Vector3(0.18, 1.25, 1.05), Vector3(-1.0, 0.62, 1.2), fuselage)
	_box(_jet, Vector3(0.18, 1.25, 1.05), Vector3(1.0, 0.62, 1.2), fuselage)
	_box(_jet, Vector3(0.16, 0.72, 1.05), Vector3(0, 0.52, 1.42), wing_mat)

	# Engine exhausts and restrained orange afterburner glow.
	_box(_jet, Vector3(0.38, 0.38, 0.48), Vector3(-0.38, -0.02, 2.0), dark)
	_box(_jet, Vector3(0.38, 0.38, 0.48), Vector3(0.38, -0.02, 2.0), dark)
	_sphere(_jet, 0.18, Vector3(-0.38, 0, 2.28), glow, Vector3(0.75, 0.75, 1.0))
	_sphere(_jet, 0.18, Vector3(0.38, 0, 2.28), glow, Vector3(0.75, 0.75, 1.0))
	_engine_glow = OmniLight3D.new()
	_engine_glow.position = Vector3(0, -0.1, 2.5)
	_engine_glow.light_color = Color(1.0, 0.22, 0.045)
	_engine_glow.light_energy = 1.1
	_engine_glow.omni_range = 8.0
	_engine_glow.shadow_enabled = false
	_jet.add_child(_engine_glow)

	# Small navigation lights.
	_box(_jet, Vector3(0.22, 0.12, 0.18), Vector3(-4.0, 0.0, 0.25), glow)
	var blue := _mat(Color(0.02, 0.18, 1.0), 0.1)
	blue.emission_enabled = true
	blue.emission = Color(0.01, 0.08, 1.0)
	blue.emission_energy_multiplier = 2.0
	_box(_jet, Vector3(0.22, 0.12, 0.18), Vector3(4.0, 0.0, 0.25), blue)


func _update_jet(delta: float) -> void:
	if not is_instance_valid(car) or _jet == null:
		return
	_jet.visible = true
	var forward := car.forward_direction()
	var side := Vector3.UP.cross(forward).normalized()
	var pass_wave := sin(_elapsed * 0.42) * 24.0
	var target := car.global_position + forward * LEAD_DISTANCE + side * pass_wave + Vector3.UP * (ALTITUDE + sin(_elapsed * 1.8) * 2.0)
	_jet.global_position = _jet.global_position.lerp(target, 1.0 - exp(-1.25 * delta))
	var flight_direction := (forward + side * cos(_elapsed * 0.42) * 0.12).normalized()
	_jet.look_at(_jet.global_position - flight_direction, Vector3.UP)
	_jet.rotate_object_local(Vector3.FORWARD, -sin(_elapsed * 0.42) * 0.08)


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material, scale: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.scale = scale
	parent.add_child(node)


func _mat(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.38
	return material
