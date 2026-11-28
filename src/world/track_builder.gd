class_name TrackBuilder
extends Node3D
## Builds the visible test circuit. Geometry is split into chunks so that the GPU
## only draws what is near the camera (important for weaker phones).

const STEP := 12.0
const STEPS_PER_CHUNK := 40
const VIEW_DISTANCE := 1500.0
const WALL_OFFSET := 0.2
const WALL_HEIGHT := 1.1
## Road cross-section as pairs of lateral edges with a surface type.
const STRIPS := [
	[-28.0, -20.0, "shoulder"], [-20.0, -19.3, "edge"], [-19.3, -6.8, "asphalt"],
	[-6.8, -6.4, "dash"], [-6.4, 6.4, "asphalt"], [6.4, 6.8, "dash"],
	[6.8, 19.3, "asphalt"], [19.3, 20.0, "edge"], [20.0, 28.0, "shoulder"],
]

var track: StadiumTrack
var _material: StandardMaterial3D


func build(p_track: StadiumTrack) -> void:
	track = p_track
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.95
	_add_ground()
	var total := int(round(track.length() / STEP))
	if total % 2 != 0:
		total += 1
	var step_length := track.length() / total
	var rng := RandomNumberGenerator.new()
	rng.seed = 1100
	var tree := _tree_mesh()
	var post := _post_mesh()
	var building := _building_mesh()
	for first in range(0, total, STEPS_PER_CHUNK):
		var last := mini(first + STEPS_PER_CHUNK, total)
		_add_road(first, last, step_length)
		var s0 := first * step_length
		var s1 := last * step_length
		_add_scatter(tree, s0, s1, 22, 34.0, 80.0, Vector2(0.8, 1.6), rng)
		_add_scatter(building, s0, s1, 5, 90.0, 170.0, Vector2(0.7, 2.2), rng)
		_add_posts(post, s0, s1)
	_add_start_line()
	_add_start_gate()


func _to_world(s: float, lateral: float, height: float = 0.0) -> Vector3:
	var p := track.point_at(s, lateral)
	return Vector3(p.x, height, p.y)


func _add_road(first: int, last: int, step_length: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(first, last):
		var s0 := i * step_length
		var s1 := (i + 1) * step_length
		var even := i % 2 == 0
		for strip: Array in STRIPS:
			var left: float = strip[0]
			var right: float = strip[1]
			var color := _surface_color(strip[2], even)
			MeshFactory.quad(tool, _to_world(s0, left), _to_world(s0, right),
				_to_world(s1, right), _to_world(s1, left), Vector3.UP, color)
		for side: float in [-1.0, 1.0]:
			var at := side * (track.half_width + WALL_OFFSET)
			var wall_color := Color(0.82, 0.84, 0.88) if even else Color(0.12, 0.35, 0.75)
			if track.is_turn(s0):
				wall_color = Color(0.92, 0.92, 0.92) if even else Color(0.85, 0.1, 0.08)
			var inward := _to_world(s0, 0.0) - _to_world(s0, at)
			MeshFactory.quad(tool, _to_world(s0, at), _to_world(s1, at),
				_to_world(s1, at, WALL_HEIGHT), _to_world(s0, at, WALL_HEIGHT), inward, wall_color)
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = _material
	add_child(instance)


func _surface_color(surface: String, even: bool) -> Color:
	var asphalt := Color(0.17, 0.18, 0.2) if even else Color(0.19, 0.2, 0.22)
	match surface:
		"shoulder":
			return Color(0.66, 0.55, 0.36)
		"edge":
			return Color(0.95, 0.95, 0.95)
		"dash":
			return Color(0.95, 0.85, 0.3) if even else asphalt
	return asphalt


func _add_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0 * track.radius + 2400.0, track.straight + 2.0 * track.radius + 2400.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.33, 0.5, 0.24)
	material.roughness = 1.0
	var instance := MeshInstance3D.new()
	instance.mesh = plane
	instance.material_override = material
	instance.position.y = -0.4
	add_child(instance)


func _add_scatter(mesh: Mesh, s0: float, s1: float, count: int, near: float, far: float,
		scales: Vector2, rng: RandomNumberGenerator) -> void:
	var transforms: Array[Transform3D] = []
	for i in count:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var at := _to_world(rng.randf_range(s0, s1), side * rng.randf_range(near, far), -0.4)
		var grow := rng.randf_range(scales.x, scales.y)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, grow, 1.0))
		transforms.append(Transform3D(basis, at))
	_add_multimesh(mesh, _to_world((s0 + s1) * 0.5, 0.0), transforms)


## Evenly spaced roadside posts give a strong sense of speed.
func _add_posts(mesh: Mesh, s0: float, s1: float) -> void:
	var transforms: Array[Transform3D] = []
	var s := s0
	while s < s1 - 1.0:
		for side: float in [-1.0, 1.0]:
			transforms.append(Transform3D(Basis(), _to_world(s, side * 24.0)))
		s += 40.0
	_add_multimesh(mesh, _to_world((s0 + s1) * 0.5, 0.0), transforms)


func _add_multimesh(mesh: Mesh, center: Vector3, transforms: Array[Transform3D]) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		var local := transforms[i]
		local.origin -= center
		multimesh.set_instance_transform(i, local)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.position = center
	instance.visibility_range_end = VIEW_DISTANCE
	add_child(instance)


func _finish(tool: SurfaceTool) -> ArrayMesh:
	var mesh := tool.commit()
	mesh.surface_set_material(0, _material)
	return mesh


func _box(tool: SurfaceTool, low: Vector3, high: Vector3, color: Color) -> void:
	var p: Array[Vector3] = [
		Vector3(low.x, low.y, low.z), Vector3(high.x, low.y, low.z),
		Vector3(high.x, low.y, high.z), Vector3(low.x, low.y, high.z),
		Vector3(low.x, high.y, low.z), Vector3(high.x, high.y, low.z),
		Vector3(high.x, high.y, high.z), Vector3(low.x, high.y, high.z),
	]
	var middle := (low + high) * 0.5
	for face: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		var a := p[face[0]]
		var c := p[face[2]]
		MeshFactory.quad(tool, a, p[face[1]], c, p[face[3]], (a + c) * 0.5 - middle, color)


func _tree_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(tool, Vector3(-0.35, 0.0, -0.35), Vector3(0.35, 2.2, 0.35), Color(0.35, 0.22, 0.1))
	MeshFactory.pyramid(tool, 1.8, 2.4, 4.2, Color(0.1, 0.42, 0.18))
	MeshFactory.pyramid(tool, 3.8, 1.7, 3.4, Color(0.15, 0.52, 0.22))
	return _finish(tool)


func _building_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(tool, Vector3(-8.0, 0.0, -8.0), Vector3(8.0, 14.0, 8.0), Color(0.78, 0.66, 0.52))
	for floor_index in 3:
		var y := 2.5 + floor_index * 4.0
		_box(tool, Vector3(-8.15, y, -8.15), Vector3(8.15, y + 1.6, 8.15), Color(0.2, 0.34, 0.5))
	return _finish(tool)


func _post_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(tool, Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 4.0, 0.15), Color(0.3, 0.32, 0.36))
	_box(tool, Vector3(-0.35, 4.0, -0.35), Vector3(0.35, 4.5, 0.35), Color(1.0, 0.75, 0.15))
	return _finish(tool)


## Chequered line where laps are counted, just above the road surface.
func _add_start_line() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 1.25
	var columns := int(track.half_width * 2.0 / cell)
	for row in 3:
		for column in columns:
			var left := -track.half_width + column * cell
			var s := row * cell
			var color := Color.WHITE if (row + column) % 2 == 0 else Color(0.04, 0.04, 0.04)
			MeshFactory.quad(tool, _to_world(s, left, 0.02), _to_world(s, left + cell, 0.02),
				_to_world(s + cell, left + cell, 0.02), _to_world(s + cell, left, 0.02), Vector3.UP, color)
	var line := MeshInstance3D.new()
	line.mesh = _finish(tool)
	add_child(line)


func _add_start_gate() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := track.half_width + 1.5
	for x: float in [-width, width]:
		_box(tool, Vector3(x - 0.5, 0.0, -0.5), Vector3(x + 0.5, 8.0, 0.5), Color(0.2, 0.22, 0.28))
	_box(tool, Vector3(-width, 6.4, -0.4), Vector3(width, 8.4, 0.4), Color(0.08, 0.2, 0.35))
	var gate := MeshInstance3D.new()
	gate.mesh = _finish(tool)
	gate.position = _to_world(40.0, 0.0)
	add_child(gate)
	var title := Label3D.new()
	title.text = "دانش‌یار"
	title.font = preload("res://assets/fonts/DejaVuSans-Bold.ttf")
	title.font_size = 160
	title.pixel_size = 0.01
	title.modulate = Color(1.0, 0.75, 0.1)
	title.position = Vector3(0.0, 7.4, 0.45)
	gate.add_child(title)
