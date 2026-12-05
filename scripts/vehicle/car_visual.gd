class_name CarVisual
extends Node3D
## Builds and animates the visible car from a CarAppearance. Has no physics.

var appearance: CarAppearance

var _body: Node3D
var _front_pivots: Array[Node3D] = []
var _spinners: Array[Node3D] = []
var _custom_wheels: Dictionary = {}
var _custom_rest: Dictionary = {}
var _tail_material: StandardMaterial3D
var _headlights: Array[SpotLight3D] = []
var _wheel_angle := 0.0


func build(new_appearance: CarAppearance) -> void:
	appearance = new_appearance
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_front_pivots.clear()
	_spinners.clear()
	_custom_wheels.clear()
	_custom_rest.clear()
	_headlights.clear()
	_tail_material = null
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	if appearance.custom_model:
		_build_custom()
	else:
		_build_body()
		_build_cabin()
		_build_details()
		_build_wheels()
	_build_headlights()


func animate(delta: float, speed: float, steer: float, braking: bool,
		lateral_acceleration: float, longitudinal_acceleration: float) -> void:
	if appearance == null:
		return
	_wheel_angle = wrapf(_wheel_angle - speed / appearance.wheel_radius * delta, -PI, PI)
	for spinner in _spinners:
		spinner.rotation.x = _wheel_angle
	for pivot in _front_pivots:
		pivot.rotation.y = -steer
	for wheel_name: String in _custom_wheels:
		var wheel: Node3D = _custom_wheels[wheel_name]
		var yaw := -steer if wheel_name.begins_with("Wheel_F") else 0.0
		var rest: Basis = _custom_rest[wheel_name]
		wheel.basis = Basis(Vector3.UP, yaw) * rest * Basis(Vector3.RIGHT, _wheel_angle)
	var weight := 1.0 - exp(-8.0 * delta)
	_body.rotation.z = lerpf(_body.rotation.z, clampf(lateral_acceleration * 0.0035, -0.05, 0.05), weight)
	_body.rotation.x = lerpf(_body.rotation.x, clampf(longitudinal_acceleration * 0.0018, -0.035, 0.025), weight)
	if _tail_material:
		_tail_material.emission_energy_multiplier = 4.0 if braking else 1.3


## Adds lightweight forward spotlights; the day/night controller sets their energy.
func _build_headlights() -> void:
	var front: Vector4 = appearance.body_sections[0]
	var headlight_y := front.w - 0.08
	var headlight_z := front.x - 0.10
	for side: float in [-1.0, 1.0]:
		var light := SpotLight3D.new()
		light.name = "Headlight_L" if side < 0.0 else "Headlight_R"
		light.position = Vector3(side * 0.48, headlight_y, headlight_z)
		light.rotation_degrees.x = -6.0
		light.light_color = Color(0.82, 0.91, 1.0)
		light.light_energy = 0.0
		light.spot_range = 48.0
		light.spot_angle = 34.0
		light.spot_attenuation = 1.35
		light.shadow_enabled = false
		light.add_to_group("vehicle_headlights")
		_body.add_child(light)
		_headlights.append(light)


func _build_custom() -> void:
	var model: Node3D = appearance.custom_model.instantiate()
	model.scale = Vector3.ONE * appearance.custom_model_scale
	model.position = appearance.custom_model_offset
	model.rotation_degrees.y = appearance.custom_model_yaw_degrees
	_body.add_child(model)
	for wheel_name: String in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var wheel := model.find_child(wheel_name, true, false) as Node3D
		if wheel:
			_custom_wheels[wheel_name] = wheel
			_custom_rest[wheel_name] = wheel.basis


func _build_body() -> void:
	var paint := _paint()
	var trim := _material(appearance.trim_color, 0.2, 0.7)
	var rings: Array[PackedVector3Array] = []
	for section in appearance.body_sections:
		var z := section.x
		var w := section.y
		var low := section.z
		var high := section.w
		var middle := low + (high - low) * 0.34
		var shoulder := high - (high - low) * 0.2
		rings.append(PackedVector3Array([
			Vector3(-w * 0.88, low, z), Vector3(-w, middle, z), Vector3(-w * 0.97, shoulder, z),
			Vector3(-w * 0.84, high, z), Vector3(w * 0.84, high, z), Vector3(w * 0.97, shoulder, z),
			Vector3(w, middle, z), Vector3(w * 0.88, low, z)]))
	# Strips 0 and 6 (rocker panels) and 7 (underside) use the dark trim.
	_loft(rings, func(strip: int, _span: int) -> Material:
		return trim if strip == 0 or strip == 6 or strip == 7 else paint)
	_cap(rings[0], paint, Vector3.FORWARD)
	_cap(rings[rings.size() - 1], paint, Vector3.BACK)


func _build_cabin() -> void:
	var paint := _paint()
	var glass := _material(appearance.glass_color, 0.7, 0.08)
	var base := appearance.cabin_base_half_width
	var rings: Array[PackedVector3Array] = []
	for section in appearance.cabin_sections:
		var z := section.x
		var w := section.y
		rings.append(PackedVector3Array([
			Vector3(-base, section.z - 0.04, z), Vector3(-w, section.w - 0.05, z),
			Vector3(-w * 0.82, section.w, z), Vector3(w * 0.82, section.w, z),
			Vector3(w, section.w - 0.05, z), Vector3(base, section.z - 0.04, z)]))
	var last_span := rings.size() - 2
	# Strips: 0/4 side windows, 1/3 roof rails, 2 roof, 5 hidden floor.
	_loft(rings, func(strip: int, span: int) -> Material:
		if strip == 0 or strip == 4:
			return glass
		if strip == 2 and (span == 0 or span == last_span):
			return glass
		return paint)


func _build_details() -> void:
	var trim := _material(appearance.trim_color, 0.2, 0.7)
	var paint := _paint()
	var front: Vector4 = appearance.body_sections[0]
	var rear: Vector4 = appearance.body_sections[appearance.body_sections.size() - 1]
	var head := _emissive(appearance.headlight_color, 1.6)
	_tail_material = _emissive(appearance.taillight_color, 1.3)
	var accent := _emissive(appearance.accent_color, 2.0)
	var rear_z := rear.x + 0.012
	var front_z := front.x - 0.012
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.40, 0.09, 0.04), Vector3(side * front.y * 0.66, front.w - 0.08, front_z), head)
		_box(Vector3(0.54, 0.11, 0.04), Vector3(side * rear.y * 0.62, rear.w - 0.14, rear_z), _tail_material)
		_cylinder(0.105, 0.14, Vector3(side * 0.46, rear.z + 0.07, rear.x - 0.01), trim)
		_cylinder(0.065, 0.02, Vector3(side * 0.46, rear.z + 0.07, rear.x + 0.065), accent)
		_box(Vector3(0.24, 0.13, 0.17), Vector3(side * 1.07, 1.03, -0.68), paint)
		_box(Vector3(0.18, 0.05, 0.08), Vector3(side * 0.93, 0.98, -0.68), trim)
		for axle: float in [appearance.front_axle_z, appearance.rear_axle_z]:
			_arch(Vector3(side * 1.0, appearance.wheel_radius, axle), side, trim)
	_box(Vector3(rear.y * 0.7, 0.025, 0.02), Vector3(0.0, rear.w - 0.14, rear_z), _tail_material)
	_box(Vector3(1.5, 0.16, 0.1), Vector3(0.0, rear.z + 0.05, rear.x - 0.01), trim)
	_box(Vector3(1.0, 0.18, 0.05), Vector3(0.0, front.z + 0.08, front_z), trim)
	var plate_position := Vector3(0.0, rear.w - 0.32, rear.x + 0.02)
	_box(Vector3(0.52, 0.14, 0.02), plate_position, _material(Color(0.92, 0.92, 0.9), 0.0, 0.6))
	var plate := Label3D.new()
	plate.text = appearance.plate_text
	plate.font = load("res://assets/fonts/Vazirmatn-Bold.ttf")
	plate.font_size = 64
	plate.pixel_size = 0.0017
	plate.modulate = Color(0.05, 0.05, 0.05)
	plate.outline_size = 0
	plate.position = plate_position + Vector3(0.0, 0.0, 0.016)
	_body.add_child(plate)
	if appearance.has_spoiler:
		var deck := rear.w
		_box(Vector3(1.55, 0.045, 0.26), Vector3(0.0, deck + 0.11, rear.x - 0.17), trim)
		for side: float in [-0.55, 0.55]:
			_box(Vector3(0.08, 0.12, 0.12), Vector3(side, deck + 0.04, rear.x - 0.2), trim)


func _build_wheels() -> void:
	var tire := _material(Color(0.012, 0.012, 0.014), 0.0, 0.9)
	var rim := _material(appearance.rim_color, 0.85, 0.3)
	var dark := _material(Color(0.07, 0.07, 0.08), 0.4, 0.5)
	var radius := appearance.wheel_radius
	var width := appearance.wheel_width
	for axle: float in [appearance.front_axle_z, appearance.rear_axle_z]:
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * appearance.axle_half_width, radius, axle)
			add_child(pivot)
			var spinner := Node3D.new()
			pivot.add_child(spinner)
			_wheel_part(spinner, radius, width, Vector3.ZERO, tire)
			_wheel_part(spinner, radius * 0.68, 0.02, Vector3(side * width * 0.5, 0, 0), dark)
			_wheel_part(spinner, radius * 0.16, 0.05, Vector3(side * (width * 0.5 + 0.015), 0, 0), rim)
			for i in appearance.spoke_count:
				var spoke := MeshInstance3D.new()
				var mesh := BoxMesh.new()
				mesh.size = Vector3(0.025, radius * 0.64, 0.055)
				mesh.material = rim
				spoke.mesh = mesh
				var turn := Basis(Vector3.RIGHT, TAU * i / appearance.spoke_count)
				spoke.transform = Transform3D(turn, turn * Vector3(0, radius * 0.34, 0) + Vector3(side * (width * 0.5 + 0.018), 0, 0))
				spinner.add_child(spoke)
			_spinners.append(spinner)
			if is_equal_approx(axle, appearance.front_axle_z):
				_front_pivots.append(pivot)


func _wheel_part(parent: Node3D, radius: float, width: float, offset: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 20
	mesh.rings = 1
	mesh.material = material
	instance.mesh = mesh
	instance.rotation.z = PI * 0.5
	instance.position = offset
	parent.add_child(instance)


## Joins consecutive cross-section rings. Each strip is smooth along the car and
## has hard edges against its neighbours.
func _loft(rings: Array[PackedVector3Array], material_for: Callable) -> void:
	var tools: Dictionary = {}
	var sides := rings[0].size()
	for span in rings.size() - 1:
		var a := rings[span]
		var b := rings[span + 1]
		var axis := Vector3.ZERO
		for i in sides:
			axis += a[i] + b[i]
		axis /= sides * 2
		for strip in sides:
			var next := (strip + 1) % sides
			var material: Material = material_for.call(strip, span)
			if not tools.has(material):
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tool.set_material(material)
				tools[material] = tool
			var surface: SurfaceTool = tools[material]
			surface.set_smooth_group(strip)
			var quad := [a[strip], a[next], b[next], b[strip]]
			var outward: Vector3 = (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25 - axis
			outward.z = 0.0
			_triangle(surface, quad[0], quad[1], quad[2], outward)
			_triangle(surface, quad[0], quad[2], quad[3], outward)
	for surface: SurfaceTool in tools.values():
		surface.generate_normals()
		var instance := MeshInstance3D.new()
		instance.mesh = surface.commit()
		_body.add_child(instance)


func _cap(ring: PackedVector3Array, material: Material, outward: Vector3) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	surface.set_smooth_group(-1)
	for i in range(1, ring.size() - 1):
		_triangle(surface, ring[0], ring[i], ring[i + 1], outward)
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	_body.add_child(instance)


## Adds a triangle wound so that its front face points along [outward].
func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var cross := (b - a).cross(c - a)
	if cross.length_squared() < 1e-10:
		return
	# Godot treats clockwise triangles as front facing.
	if cross.dot(outward) > 0.0:
		var swap := b
		b = c
		c = swap
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


## Dark half ring above a wheel.
func _arch(center: Vector3, side: float, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	surface.set_smooth_group(-1)
	var inner := appearance.wheel_radius + 0.015
	var outer := inner + 0.085
	var steps := 12
	for i in steps:
		var a0 := PI * i / steps
		var a1 := PI * (i + 1) / steps
		var p0 := center + Vector3(0, sin(a0), cos(a0)) * inner
		var p1 := center + Vector3(0, sin(a0), cos(a0)) * outer
		var p2 := center + Vector3(0, sin(a1), cos(a1)) * outer
		var p3 := center + Vector3(0, sin(a1), cos(a1)) * inner
		_triangle(surface, p0, p1, p2, Vector3(side, 0, 0))
		_triangle(surface, p0, p2, p3, Vector3(side, 0, 0))
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	_body.add_child(instance)


func _box(size: Vector3, at: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	instance.position = at
	_body.add_child(instance)


## Cylinder lying along the length of the car.
func _cylinder(radius: float, length: float, at: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 14
	mesh.rings = 1
	mesh.material = material
	instance.mesh = mesh
	instance.rotation.x = PI * 0.5
	instance.position = at
	_body.add_child(instance)


var _paint_material: StandardMaterial3D


func _paint() -> StandardMaterial3D:
	if _paint_material == null or _paint_material.albedo_color != appearance.paint_color:
		_paint_material = _material(appearance.paint_color, appearance.paint_metallic, appearance.paint_roughness)
	return _paint_material


func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.0, 0.4)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material
