class_name CockpitInterior
extends Node3D
## Lightweight procedural 3D driver cabin, shown only in cockpit camera mode.

const DARK := Color(0.018, 0.022, 0.029)
const LEATHER := Color(0.075, 0.061, 0.052)
const TRIM := Color(0.16, 0.18, 0.20)
const METAL := Color(0.42, 0.47, 0.52)
const BLUE := Color(0.035, 0.42, 0.62)
const SCREEN := Color(0.015, 0.12, 0.15)
const SKIN := Color(0.55, 0.34, 0.25)

var steering := 0.0:
	set(value):
		steering = clampf(value, -1.0, 1.0)
		if is_instance_valid(_wheel_pivot):
			_wheel_pivot.rotation.z = -steering * 0.42

var _wheel_pivot: Node3D


func _ready() -> void:
	_build_dashboard()
	_build_console()
	_build_seats_and_doors()
	_build_steering_wheel()
	_build_windshield_frame()


func _build_dashboard() -> void:
	_box(Vector3(1.82, 0.22, 0.62), Vector3(0, 0.83, -0.86), LEATHER, 0.08)
	_box(Vector3(1.78, 0.045, 0.54), Vector3(0, 0.95, -0.86), TRIM, 0.025)
	# Driver instrument hood and inset digital cluster.
	_box(Vector3(0.62, 0.19, 0.27), Vector3(-0.53, 1.02, -0.72), DARK, 0.06)
	_box(Vector3(0.48, 0.105, 0.018), Vector3(-0.53, 1.035, -0.575), SCREEN, 0.012)
	_box(Vector3(0.025, 0.018, 0.012), Vector3(-0.53, 1.035, -0.56), BLUE, 0.005)
	# Centre infotainment display and metallic bezel.
	_box(Vector3(0.46, 0.29, 0.055), Vector3(0.35, 1.04, -0.78), METAL, 0.025)
	_box(Vector3(0.41, 0.24, 0.018), Vector3(0.35, 1.04, -0.745), SCREEN, 0.012)
	_box(Vector3(0.28, 0.012, 0.008), Vector3(0.35, 0.985, -0.73), BLUE, 0.003)
	# Air vents with horizontal slats.
	for x in [-0.08, 0.76]:
		_box(Vector3(0.25, 0.09, 0.035), Vector3(x, 0.99, -0.78), DARK, 0.012)
		for row in 3:
			_box(Vector3(0.21, 0.008, 0.012), Vector3(x, 0.96 + row * 0.025, -0.755), METAL, 0.003)
	# Passenger-side glovebox and accent strip.
	_box(Vector3(0.53, 0.16, 0.025), Vector3(0.65, 0.79, -0.54), DARK, 0.025)
	_box(Vector3(1.35, 0.012, 0.012), Vector3(0.17, 0.88, -0.54), BLUE, 0.004)


func _build_console() -> void:
	_box(Vector3(0.48, 0.16, 0.92), Vector3(0.0, 0.48, 0.10), DARK, 0.06)
	_box(Vector3(0.40, 0.055, 0.30), Vector3(0.0, 0.61, -0.13), TRIM, 0.025)
	# Gear selector.
	_cylinder(0.055, 0.16, Vector3(0.0, 0.72, -0.12), METAL)
	_sphere(0.075, Vector3(0.0, 0.81, -0.12), DARK)
	# Cup holders and console buttons.
	for x in [-0.13, 0.13]:
		_cylinder(0.065, 0.025, Vector3(x, 0.59, 0.28), DARK)
	for i in 3:
		_box(Vector3(0.055, 0.012, 0.045), Vector3(-0.12 + i * 0.12, 0.64, -0.30), BLUE, 0.008)


func _build_seats_and_doors() -> void:
	# Seat backs and cushions are kept low so they do not block the windshield.
	for x in [-0.48, 0.48]:
		_box(Vector3(0.42, 0.62, 0.20), Vector3(x, 0.57, 0.88), LEATHER, 0.10)
		_box(Vector3(0.44, 0.14, 0.48), Vector3(x, 0.25, 0.54), DARK, 0.07)
		_box(Vector3(0.10, 0.48, 0.48), Vector3(x * 2.0, 0.58, 0.20), LEATHER, 0.06)
	# Door tops, inner panels and metallic handles.
	for side in [-1.0, 1.0]:
		_box(Vector3(0.16, 0.38, 1.35), Vector3(side * 0.91, 0.59, 0.20), DARK, 0.05)
		_box(Vector3(0.035, 0.025, 0.32), Vector3(side * 0.82, 0.76, 0.10), METAL, 0.01)


func _build_steering_wheel() -> void:
	_wheel_pivot = Node3D.new()
	_wheel_pivot.position = Vector3(-0.52, 1.03, 0.37)
	add_child(_wheel_pivot)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.285
	rim.outer_radius = 0.325
	rim.rings = 36
	rim.ring_segments = 10
	_mesh(rim, Vector3.ZERO, DARK, Vector3(PI * 0.5, 0, 0), _wheel_pivot)
	# Three spokes and central hub.
	_box(Vector3(0.055, 0.42, 0.055), Vector3(0, 0, 0), METAL, 0.018, _wheel_pivot)
	_box(Vector3(0.48, 0.055, 0.055), Vector3(0, -0.04, 0), DARK, 0.018, _wheel_pivot)
	_box(Vector3(0.16, 0.15, 0.065), Vector3(0, 0, -0.01), TRIM, 0.035, _wheel_pivot)
	_box(Vector3(0.09, 0.08, 0.012), Vector3(0, 0, -0.048), BLUE, 0.02, _wheel_pivot)
	# Driver forearms and hands on the wheel.
	for side in [-1.0, 1.0]:
		_capsule(0.065, 0.34, Vector3(side * 0.36, -0.28, 0.17), SKIN, Vector3(0, 0, side * -0.45), _wheel_pivot)
		_sphere(0.075, Vector3(side * 0.245, 0.19, 0.01), SKIN, _wheel_pivot)


func _build_windshield_frame() -> void:
	# Slim A-pillars and roof header frame the real 3D road view.
	for side in [-1.0, 1.0]:
		_box(Vector3(0.075, 1.0, 0.09), Vector3(side * 0.91, 1.30, -0.90), DARK, 0.025)
	_box(Vector3(1.85, 0.075, 0.12), Vector3(0, 1.78, -0.90), DARK, 0.03)
	# Rear-view mirror.
	_box(Vector3(0.26, 0.07, 0.08), Vector3(0.0, 1.52, -0.60), DARK, 0.02)
	_box(Vector3(0.22, 0.045, 0.018), Vector3(0.0, 1.52, -0.55), METAL, 0.01)


func _box(dimensions: Vector3, at: Vector3, color: Color, bevel: float = 0.0, parent: Node3D = self) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	if bevel > 0.0:
		mesh.subdivide_width = 1
	var material := _material(color)
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)


func _cylinder(radius: float, height: float, at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.material = _material(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)


func _sphere(radius: float, at: Vector3, color: Color, parent: Node3D = self) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = _material(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)


func _capsule(radius: float, height: float, at: Vector3, color: Color, angles: Vector3, parent: Node3D) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.material = _material(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.rotation = angles
	parent.add_child(instance)


func _mesh(mesh: Mesh, at: Vector3, color: Color, angles: Vector3, parent: Node3D) -> void:
	var instance := MeshInstance3D.new()
	mesh.surface_set_material(0, _material(color)) if mesh.get_surface_count() > 0 else null
	instance.mesh = mesh
	instance.position = at
	instance.rotation = angles
	parent.add_child(instance)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.42 if color == METAL else 0.08
	material.roughness = 0.38
	return material
