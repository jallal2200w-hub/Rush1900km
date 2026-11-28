class_name RoadBuilder
extends RefCounted
## Turns a RoadPath into meshes and barrier collision, split into chunks so that
## streaming can later load and free roads piece by piece.

const SEGMENTS_PER_CHUNK := 24
const RAIL_OFFSET := 0.7
const BARRIER_LAYER := 2

const ROAD_SHADER := preload("res://assets/shaders/road.gdshader")


static func build(road: RoadPath) -> Node3D:
	var root := Node3D.new()
	root.name = "Road"
	var material := _road_material(road)
	var rail_material := StandardMaterial3D.new()
	rail_material.albedo_color = Color(0.72, 0.74, 0.78)
	rail_material.metallic = 0.6
	rail_material.roughness = 0.45
	rail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var segments := road.points.size() if road.closed else road.points.size() - 1
	var distances := PackedFloat32Array([0.0])
	for i in segments:
		distances.append(distances[i] + road.points[i].distance_to(road.points[(i + 1) % road.points.size()]))
	var start := 0
	while start < segments:
		var end := mini(start + SEGMENTS_PER_CHUNK, segments)
		var chunk := Node3D.new()
		chunk.name = "Chunk%d" % (start / SEGMENTS_PER_CHUNK)
		root.add_child(chunk)
		chunk.add_child(_surface(road, start, end, distances, material))
		if road.guardrails:
			_add_rails(chunk, road, start, end, rail_material)
		start = end
	return root


## Left (side = -1) or right (side = 1) edge point at [index], [offset] metres from centre.
static func edge(road: RoadPath, index: int, side: float, offset: float) -> Vector3:
	var i := index % road.points.size()
	var tangent := road.tangent(i)
	var right := tangent.cross(Vector3.UP).normalized()
	return road.points[i] + right * side * offset


static func _road_material(road: RoadPath) -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 19
	noise.frequency = 0.12
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	var material := ShaderMaterial.new()
	material.shader = ROAD_SHADER
	material.set_shader_parameter("grain", texture)
	material.set_shader_parameter("road_width", road.width)
	material.set_shader_parameter("lanes", float(road.lanes))
	return material


static func _surface(road: RoadPath, start: int, end: int, distances: PackedFloat32Array, material: Material) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var half := road.width * 0.5
	for i in range(start, end + 1):
		for side: float in [-1.0, 1.0]:
			vertices.append(edge(road, i, side, half))
			normals.append(Vector3.UP)
			uvs.append(Vector2(0.0 if side < 0.0 else 1.0, distances[i]))
	for i in end - start:
		var base := i * 2
		# Clockwise seen from above: left, next left, right / right, next left, next right.
		indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.name = "Surface"
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _add_rails(chunk: Node3D, road: RoadPath, start: int, end: int, material: Material) -> void:
	var offset := road.width * 0.5 + RAIL_OFFSET
	var beam := SurfaceTool.new()
	beam.begin(Mesh.PRIMITIVE_TRIANGLES)
	beam.set_material(material)
	var faces := PackedVector3Array()
	var posts: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for i in range(start, end):
			var a := edge(road, i, side, offset)
			var b := edge(road, i + 1, side, offset)
			var inward := (road.points[i % road.points.size()] - a).normalized()
			_quad(beam, a + Vector3.UP * 0.48, b + Vector3.UP * 0.48, b + Vector3.UP * 0.86, a + Vector3.UP * 0.86, inward)
			var low := Vector3.UP * -0.3
			var high := Vector3.UP * 1.6
			faces.append_array(PackedVector3Array([a + low, b + low, b + high, a + low, b + high, a + high]))
			posts.append(edge(road, i, side, offset + 0.08))
	var rail := MeshInstance3D.new()
	rail.name = "Rail"
	rail.mesh = beam.commit()
	chunk.add_child(rail)

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.12, 0.8, 0.12)
	post_mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = post_mesh
	multimesh.instance_count = posts.size()
	for i in posts.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, posts[i] + Vector3.UP * 0.4))
	var post_instance := MultiMeshInstance3D.new()
	post_instance.name = "Posts"
	post_instance.multimesh = multimesh
	chunk.add_child(post_instance)

	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.name = "Barrier"
	body.collision_layer = BARRIER_LAYER
	body.collision_mask = 0
	body.add_child(collision)
	chunk.add_child(body)


static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	for vertex: Vector3 in [a, b, c, a, c, d]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)
