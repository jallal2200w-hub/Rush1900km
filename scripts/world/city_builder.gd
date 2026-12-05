class_name CityBuilder
extends Node3D
## Builds the surroundings of the straight road: mapped buildings, trees, parks and
## pedestrian bridges, roadside flowers, Milad Tower and the Alborz mountains.
## Geometry is split into chunks so that the GPU only draws what is near the camera.

const CHUNK := 400.0
## Scenery repeated before the start and after the end, so the wrap-around is seamless.
const MARGIN := 2400.0
const BUILDING_VIEW := 2200.0
const TREE_VIEW := 900.0
const FLOWER_VIEW := 480.0
## The land lies a little below the road, so that the two never flicker in the distance.
const GROUND := -0.6
const VERGE := -0.05
const FACADES: Array[Color] = [
	Color(0.80, 0.68, 0.52), Color(0.86, 0.82, 0.74), Color(0.68, 0.45, 0.34),
	Color(0.62, 0.62, 0.64), Color(0.90, 0.76, 0.56), Color(0.55, 0.50, 0.47),
]
const BUILDING_SHADER := "shader_type spatial;
render_mode specular_disabled;
void fragment() {
	float wall = step(-0.5, UV.y);
	vec2 cell = UV / 3.2;
	vec2 f = fract(cell);
	float window = step(0.2, f.x) * step(f.x, 0.8) * step(0.28, f.y) * step(f.y, 0.84) * step(0.9, UV.y) * wall;
	float far_away = smoothstep(0.25, 0.7, max(fwidth(cell.x), fwidth(cell.y)));
	window = mix(window, 0.3 * wall, far_away);
	float ledge = step(f.y, 0.07) * wall * (1.0 - far_away);
	float pick = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 glass = mix(vec3(0.07, 0.12, 0.19), vec3(0.50, 0.58, 0.66), pick * pick);
	ALBEDO = mix(mix(COLOR.rgb, COLOR.rgb * 0.7, ledge), glass, window);
	ROUGHNESS = mix(0.95, 0.3, window);
}"

var road_length: float
var half_width: float
var map: CityData
var _material: StandardMaterial3D
var _building_material := ShaderMaterial.new()


func build(p_map: CityData, p_half_width: float) -> void:
	map = p_map
	road_length = map.length
	half_width = p_half_width
	_material = SceneryMeshes.material()
	var shader := Shader.new()
	shader.code = BUILDING_SHADER
	_building_material.shader = shader
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900
	var trees := SceneryMeshes.trees()
	var flowers := SceneryMeshes.flowers()
	var chunks := _sort_into_chunks(rng, trees.size())
	var first := int(floor(-MARGIN / CHUNK))
	var last := int(ceil((road_length + MARGIN) / CHUNK))
	for index in range(first, last):
		var s0 := index * CHUNK
		var center := _to_world(s0 + CHUNK * 0.5, 0.0)
		var content: Dictionary = chunks.get(index, {})
		_add_buildings(content.get("buildings", []), center)
		_add_green(content.get("green", []))
		var planted: Array = content.get("trees", [])
		var by_kind: Array[Array] = []
		for kind in trees.size():
			by_kind.append([])
		for item: Vector3 in planted:  # (s, x, kind)
			by_kind[int(item.z)].append(_plant(item.x, item.y, rng.randf_range(0.8, 1.25), rng))
		# Verge planting: a row of mixed trees and a continuous flower border on both sides.
		var s := s0
		while s < s0 + CHUNK - 1.0:
			for side: float in [-1.0, 1.0]:
				var kind := int(fposmod(floor(s / 96.0), float(trees.size())))
				by_kind[kind].append(_plant(s + rng.randf_range(-2.0, 2.0), side * (half_width + rng.randf_range(5.5, 8.0)),
					rng.randf_range(0.75, 1.1), rng))
			s += 16.0
		for kind in trees.size():
			var list: Array[Transform3D] = []
			list.assign(by_kind[kind])
			_add_multimesh(trees[kind], center, list, TREE_VIEW)
		_add_flower_border(flowers, s0, center, rng)
		_add_lamps(s0, center)
		_add_verges(center)
	for s in map.bridges:
		for copy: float in _copies(s):
			var bridge := Footbridge.new()
			add_child(bridge)
			bridge.position = _to_world(copy, 0.0)
			bridge.build(Hadith.for_bridge(map.bridges.find(s)), _material)
	var tower := MiladTower.new()
	tower.name = "MiladTower"
	# Keep the tower on the mapped south side, but bring it closer to the expressway so it reads clearly from the driver's camera.
	tower.position = _to_world(map.milad.x, map.milad.y * 0.55, GROUND)
	add_child(tower)
	_add_tower_approach(tower.position)
	var mountains := Mountains.new()
	add_child(mountains)
	mountains.build(road_length, map.north_side())


## A broad, lit pedestrian path links the highway-side verge to Milad Tower's entrance.
func _add_tower_approach(tower_position: Vector3) -> void:
	var entrance_x := tower_position.x - 28.5
	var verge_x := -half_width - 12.0
	var length := absf(entrance_x - verge_x)
	var center_x := (entrance_x + verge_x) * 0.5
	var path := MeshInstance3D.new()
	path.name = "MiladPedestrianApproach"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(length, 0.16, 5.5)
	path.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.43, 0.34)
	material.roughness = 0.9
	path.material_override = material
	path.position = Vector3(center_x, 0.02, tower_position.z)
	add_child(path)
	var path_body := StaticBody3D.new()
	path_body.name = "MiladPedestrianPathCollision"
	var path_collision := CollisionShape3D.new()
	var path_shape := BoxShape3D.new()
	path_shape.size = Vector3(length, 0.16, 5.5)
	path_collision.shape = path_shape
	path_body.position = path.position
	path_body.add_child(path_collision)
	add_child(path_body)
	for side: float in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		rail.name = "MiladApproachEdge"
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(length, 0.55, 0.12)
		rail.mesh = rail_mesh
		var rail_material := StandardMaterial3D.new()
		rail_material.albedo_color = Color(0.36, 0.29, 0.19)
		rail.material_override = rail_material
		rail.position = Vector3(center_x, 0.34, tower_position.z + side * 2.7)
		add_child(rail)


## s and its repetitions that fall inside the built stretch.
func _copies(s: float) -> Array[float]:
	var result: Array[float] = []
	for shift: float in [-road_length, 0.0, road_length]:
		var moved := s + shift
		if moved >= -MARGIN and moved <= road_length + MARGIN:
			result.append(moved)
	return result


func _sort_into_chunks(rng: RandomNumberGenerator, tree_kinds: int) -> Dictionary:
	var chunks := {}
	for building: Dictionary in map.buildings:
		for s: float in _copies(float(building["s"])):
			_bucket(chunks, s, "buildings").append([s, building])
	for tree in map.trees:
		var kind := rng.randi_range(0, tree_kinds - 1)
		for s: float in _copies(tree.x):
			_bucket(chunks, s, "trees").append(Vector3(s, tree.y, kind))
	for polygon in map.green:
		if polygon.size() < 3:
			continue
		var middle := Vector2.ZERO
		for point in polygon:
			middle += point / polygon.size()
		for s: float in _copies(middle.x):
			var moved := PackedVector2Array()
			for point in polygon:
				moved.append(point + Vector2(s - middle.x, 0.0))
			_bucket(chunks, s, "green").append(moved)
		# Parks and woods on the map are planted with trees inside their outline.
		var low := polygon[0]
		var high := polygon[0]
		for point in polygon:
			low = low.min(point)
			high = high.max(point)
		var wanted := mini(int((high.x - low.x) * (high.y - low.y) / 350.0), 60)
		for i in wanted:
			var at := Vector2(rng.randf_range(low.x, high.x), rng.randf_range(low.y, high.y))
			if absf(at.y) < 28.0 or absf(at.y) > 220.0 or not Geometry2D.is_point_in_polygon(at, polygon):
				continue
			var kind := rng.randi_range(0, tree_kinds - 1)
			for s: float in _copies(at.x):
				_bucket(chunks, s, "trees").append(Vector3(s, at.y, kind))
	return chunks


func _bucket(chunks: Dictionary, s: float, key: String) -> Array:
	var index := int(floor(s / CHUNK))
	if not chunks.has(index):
		chunks[index] = {}
	var chunk: Dictionary = chunks[index]
	if not chunk.has(key):
		chunk[key] = []
	return chunk[key]


## The road runs towards -Z; "lateral" is +X (to the right).
func _to_world(s: float, lateral: float, height: float = 0.0) -> Vector3:
	return Vector3(lateral, height, -s)


func _plant(s: float, lateral: float, grow: float, rng: RandomNumberGenerator) -> Transform3D:
	var turned := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(grow, grow, grow))
	return Transform3D(turned, _to_world(s, lateral, GROUND))


func _add_mesh_node(tool: SurfaceTool, material: Material, at: Vector3, view: float) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = material
	instance.position = at
	instance.visibility_range_end = view
	add_child(instance)


## Strips of soil between the road and the land, for the flower beds and verge trees.
func _add_verges(center: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := CHUNK * 0.5
	for side: float in [-1.0, 1.0]:
		var inner := side * half_width
		var outer := side * (half_width + 9.0)
		MeshFactory.quad(tool, Vector3(inner, VERGE, half), Vector3(outer, VERGE, half),
			Vector3(outer, VERGE, -half), Vector3(inner, VERGE, -half), Vector3.UP, Color(0.30, 0.40, 0.16))
		MeshFactory.quad(tool, Vector3(outer, VERGE, half), Vector3(outer + side, GROUND, half),
			Vector3(outer + side, GROUND, -half), Vector3(outer, VERGE, -half), Vector3.UP, Color(0.40, 0.36, 0.24))
	_add_mesh_node(tool, _material, center, BUILDING_VIEW)


## Street lamps on one side give a sense of speed.
func _add_lamps(s0: float, center: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := -(half_width + 1.6)
	for i in 10:
		var z := CHUNK * 0.5 - i * (CHUNK / 10.0)
		MeshFactory.box(tool, Vector3(x - 0.14, -0.1, z - 0.12), Vector3(x + 0.12, 8.0, z + 0.12), Color(0.45, 0.47, 0.5))
		MeshFactory.box(tool, Vector3(x - 0.14, 7.8, z - 0.12), Vector3(x + 2.2, 8.0, z + 0.12), Color(0.45, 0.47, 0.5))
		MeshFactory.box(tool, Vector3(x + 1.6, 7.65, z - 0.22), Vector3(x + 2.4, 7.85, z + 0.22), Color(1.0, 0.85, 0.45))
	_add_mesh_node(tool, _material, center, BUILDING_VIEW)

	# A small number of real, shadow-free lights keeps the road readable at night on mobile.
	for i in [2, 7]:
		var z := CHUNK * 0.5 - float(i) * (CHUNK / 10.0)
		var lamp_light := OmniLight3D.new()
		lamp_light.name = "StreetLampLight"
		lamp_light.position = Vector3(x + 2.0, 7.45, z)
		lamp_light.light_color = Color(1.0, 0.78, 0.48)
		lamp_light.light_energy = 0.0
		lamp_light.omni_range = 18.0
		lamp_light.omni_attenuation = 2.0
		lamp_light.shadow_enabled = false
		lamp_light.add_to_group("street_lights")
		add_child(lamp_light)


func _add_green(polygons: Array) -> void:
	if polygons.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for polygon: PackedVector2Array in polygons:
		var indices := Geometry2D.triangulate_polygon(polygon)
		for i in range(0, indices.size(), 3):
			var a := polygon[indices[i]]
			var b := polygon[indices[i + 1]]
			var c := polygon[indices[i + 2]]
			MeshFactory.triangle(tool, _to_world(a.x, a.y, GROUND + 0.2), _to_world(b.x, b.y, GROUND + 0.2),
				_to_world(c.x, c.y, GROUND + 0.2), Vector3.UP, Color(0.28, 0.43, 0.17))
			count += 1
	if count > 0:
		_add_mesh_node(tool, _material, Vector3.ZERO, 0.0)  # vertices are in world space


## Extrudes every mapped footprint to its height.
func _add_buildings(items: Array, center: Vector3) -> void:
	if items.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for item: Array in items:
		var s: float = item[0]
		var data: Dictionary = item[1]
		var lateral := float(data["x"])
		var height := float(data["h"])
		var color := FACADES[absi(int(float(data["s"]) * 7.0 + lateral * 3.0)) % FACADES.size()]
		var origin := _to_world(s, lateral, GROUND) - center
		var outline := PackedVector2Array()  # local (x, z)
		for point: Array in data["p"]:
			outline.append(Vector2(float(point[1]), -float(point[0])))
		var middle := Vector2.ZERO
		for point in outline:
			middle += point / outline.size()
		var along := 0.0
		for i in outline.size():
			var p := outline[i]
			var q := outline[(i + 1) % outline.size()]
			var width := p.distance_to(q)
			var normal := (q - p).orthogonal().normalized()
			if Geometry2D.is_point_in_polygon((p + q) * 0.5 + normal * 0.05, outline):
				normal = -normal
			_wall(tool, origin + Vector3(p.x, 0.0, p.y), origin + Vector3(q.x, 0.0, q.y),
				height, along, along + width, Vector3(normal.x, 0.0, normal.y), color)
			along += width
		var roof := Geometry2D.triangulate_polygon(outline)
		for i in range(0, roof.size(), 3):
			for corner: int in _clockwise_from_above(outline, roof[i], roof[i + 1], roof[i + 2]):
				tool.set_color(color.darkened(0.35))
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(0.0, -1.0))
				tool.add_vertex(origin + Vector3(outline[corner].x, height, outline[corner].y))
	_add_mesh_node(tool, _building_material, center, BUILDING_VIEW)


## Orders a triangle so that Godot shows its front face to someone looking down.
func _clockwise_from_above(outline: PackedVector2Array, i: int, j: int, k: int) -> Array[int]:
	var a := outline[i]
	if (outline[j] - a).cross(outline[k] - a) < 0.0:
		return [i, k, j]
	return [i, j, k]


func _wall(tool: SurfaceTool, a: Vector3, b: Vector3, height: float, u0: float, u1: float,
		outward: Vector3, color: Color) -> void:
	var up := Vector3(0.0, height, 0.0)
	var points: Array[Vector3] = [a, b, b + up, a, b + up, a + up]
	var uvs: Array[Vector2] = [Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, height),
		Vector2(u0, 0.0), Vector2(u1, height), Vector2(u0, height)]
	var order: Array[int] = [0, 1, 2, 3, 4, 5]
	if (up).cross(b - a).dot(outward) < 0.0:
		order = [0, 2, 1, 3, 5, 4]
	for i in order:
		tool.set_color(color)
		tool.set_normal(outward)
		tool.set_uv(uvs[i])
		tool.add_vertex(points[i])


func _add_flower_border(flowers: Array[ArrayMesh], s0: float, center: Vector3, rng: RandomNumberGenerator) -> void:
	var lists: Array[Array] = []
	for kind in flowers.size():
		lists.append([])
	var s := s0
	while s < s0 + CHUNK - 0.5:
		for side: float in [-1.0, 1.0]:
			# Beds of one colour about 24 m long, like municipal planting.
			var kind := int(fposmod(floor(s / 24.0) + (2.0 if side > 0.0 else 0.0), float(flowers.size())))
			var at := _plant(s + rng.randf_range(-0.6, 0.6), side * (half_width + rng.randf_range(2.3, 3.7)),
				rng.randf_range(0.8, 1.3), rng)
			at.origin.y = VERGE
			lists[kind].append(at)
		s += 3.0
	for kind in flowers.size():
		var list: Array[Transform3D] = []
		list.assign(lists[kind])
		_add_multimesh(flowers[kind], center, list, FLOWER_VIEW)


func _add_multimesh(mesh: Mesh, center: Vector3, transforms: Array[Transform3D], view: float) -> void:
	if transforms.is_empty():
		return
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
	instance.visibility_range_end = view
	instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(instance)
