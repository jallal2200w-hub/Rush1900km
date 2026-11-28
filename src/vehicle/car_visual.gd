class_name CarVisual
extends Node3D
## Low-poly sports car built from code. Faces -Z; the origin is on the ground.

const WHEEL_RADIUS := 0.42

var _wheels: Array[Node3D] = []
var _front_pivots: Array[Node3D] = []
var _brake_material: StandardMaterial3D
var _glow_material: StandardMaterial3D
var _flames: Array[MeshInstance3D] = []
var _flame_material: StandardMaterial3D
var _spin: float = 0.0


func _ready() -> void:
	var paint := _material(Color(0.9, 0.08, 0.1), 0.5, 0.3)
	var glass := _material(Color(0.05, 0.09, 0.14), 0.7, 0.1)
	var dark := _material(Color(0.05, 0.05, 0.06), 0.1, 0.8)
	var rim := _material(Color(0.75, 0.78, 0.82), 0.8, 0.3)
	var stripe := _material(Color(1.0, 0.75, 0.05), 0.4, 0.35)

	# Side profiles as (z, y) points; negative z is the front.
	_add_mesh(MeshFactory.extrude(PackedVector2Array([
		Vector2(-2.35, 0.3), Vector2(-2.3, 0.55), Vector2(-1.2, 0.82), Vector2(1.7, 0.95),
		Vector2(2.25, 0.85), Vector2(2.3, 0.35),
	]), 1.9), paint, Vector3.ZERO)
	_add_mesh(MeshFactory.extrude(PackedVector2Array([
		Vector2(-0.95, 0.8), Vector2(-0.15, 1.32), Vector2(0.8, 1.32), Vector2(1.55, 0.9),
	]), 1.45), glass, Vector3.ZERO)
	_add_box(Vector3(1.2, 0.06, 0.85), paint, Vector3(0.0, 1.34, 0.32))
	_add_box(Vector3(0.28, 0.04, 1.15), stripe, Vector3(0.0, 0.79, -1.55), Vector3(0.235, 0.0, 0.0))
	_add_box(Vector3(2.0, 0.07, 0.42), dark, Vector3(0.0, 1.28, 2.05))
	for x in [-0.65, 0.65]:
		_add_box(Vector3(0.08, 0.4, 0.2), dark, Vector3(x, 1.08, 2.05))
	_add_box(Vector3(2.0, 0.12, 0.5), dark, Vector3(0.0, 0.28, -2.15))

	var headlight := _material(Color(1.0, 0.97, 0.8), 0.0, 0.4, Color(1.0, 0.95, 0.75))
	_brake_material = _material(Color(0.5, 0.0, 0.0), 0.0, 0.4, Color(1.0, 0.05, 0.02))
	for x in [-0.62, 0.62]:
		_add_box(Vector3(0.42, 0.1, 0.08), headlight, Vector3(x, 0.5, -2.34))
		_add_box(Vector3(0.5, 0.14, 0.08), _brake_material, Vector3(x, 0.7, 2.3))

	for z in [-1.45, 1.45]:
		for x in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, WHEEL_RADIUS, z)
			add_child(pivot)
			var wheel := Node3D.new()
			pivot.add_child(wheel)
			_add_wheel_part(wheel, WHEEL_RADIUS, 0.36, dark)
			_add_wheel_part(wheel, 0.24, 0.38, rim)
			var spoke := MeshInstance3D.new()
			var bar := BoxMesh.new()
			bar.size = Vector3(0.4, 0.09, 0.62)
			spoke.mesh = bar
			spoke.material_override = rim
			wheel.add_child(spoke)
			_wheels.append(wheel)
			if z < 0.0:
				_front_pivots.append(pivot)

	var shadow := _material(Color(0, 0, 0, 0.45), 0.0, 1.0)
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_flat(Vector2(2.5, 4.9), shadow, 0.025)
	_glow_material = shadow.duplicate() as StandardMaterial3D
	_add_flat(Vector2(3.2, 5.4), _glow_material, 0.04)

	_flame_material = shadow.duplicate() as StandardMaterial3D
	for x in [-0.45, 0.45]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.17
		cone.height = 1.2
		cone.radial_segments = 8
		cone.rings = 1
		var flame := _add_mesh(cone, _flame_material, Vector3(x, 0.45, 2.9))
		flame.rotation.x = PI * 0.5
		flame.visible = false
		_flames.append(flame)


func animate(session: DriveSession, input: DriveInput, delta: float) -> void:
	_spin = fposmod(_spin - session.car.speed * delta / WHEEL_RADIUS, TAU)
	for wheel in _wheels:
		wheel.rotation.x = _spin
	for pivot in _front_pivots:
		pivot.rotation.y = -session.car.steer * 0.4
	_brake_material.emission_energy_multiplier = 2.5 if input.brake > 0.0 else 0.25
	var stage := SpeedStages.stage_for(session.car.speed_kmh())
	var color := SpeedStages.color_for(stage)
	_glow_material.albedo_color = Color(color, 0.0 if stage < 2 else 0.08 + 0.05 * stage)
	_flame_material.albedo_color = Color(color.lightened(0.3), 0.85)
	var burning := stage >= 4 and input.throttle > 0.0
	for flame in _flames:
		flame.visible = burning
		flame.scale = Vector3(1.0, randf_range(0.7, 1.0) * (0.4 + stage * 0.15), 1.0)


func _material(color: Color, metallic: float, roughness: float,
		emission: Color = Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
	return material


func _add_mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
	return instance


func _add_box(box_size: Vector3, material: Material, at: Vector3, angle: Vector3 = Vector3.ZERO) -> void:
	var box := BoxMesh.new()
	box.size = box_size
	_add_mesh(box, material, at).rotation = angle


func _add_flat(flat_size: Vector2, material: Material, height: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = flat_size
	_add_mesh(plane, material, Vector3(0.0, height, 0.0))


func _add_wheel_part(parent: Node3D, radius: float, width: float, material: Material) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = width
	cylinder.radial_segments = 14
	cylinder.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = cylinder
	instance.material_override = material
	instance.rotation.z = PI * 0.5
	parent.add_child(instance)
