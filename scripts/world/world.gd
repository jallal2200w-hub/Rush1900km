class_name World
extends Node3D
## The driving world: environment, ground, roads from the active map and scenery.

var map_config_path: String = Settings.selected_map_config
var provider: MapDataProvider
var roads: Array[RoadPath] = []
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var day_night_cycle: DayNightCycle
## Set for a straight real-world map; null for other maps.
var city: CityData
var speedway := false
## Non-empty when the map could not be loaded.
var load_error := ""


func _ready() -> void:
	world_environment = EnvironmentBuilder.create_environment()
	add_child(world_environment)
	sun = EnvironmentBuilder.create_sun()
	add_child(sun)
	day_night_cycle = DayNightCycle.new()
	day_night_cycle.name = "DayNightCycle"
	add_child(day_night_cycle)
	day_night_cycle.setup(world_environment, sun)

	provider = MapDataProvider.create_from_config(map_config_path)
	if provider:
		roads = provider.load_roads()
	if provider is OsmStraightProvider:
		city = (provider as OsmStraightProvider).city
	speedway = provider is SpeedwayProvider
	if roads.is_empty():
		load_error = provider.last_error if provider else "Invalid map config"
		push_error(load_error)
		var fallback := RoadPath.new()
		fallback.points = PackedVector3Array([Vector3(0, 0, 20), Vector3(0, 0, -500)])
		roads = [fallback]

	var bounds := _bounds()
	var center := bounds.get_center()
	var extent := maxf(bounds.size.x, bounds.size.z) * 0.5
	_add_ground(center, extent + 4000.0)
	for road in roads:
		add_child(RoadBuilder.build(road))
	if city:
		# Road before the start and after the end, so continuing past the end looks seamless.
		add_child(RoadBuilder.build(OsmStraightProvider.straight(-CityBuilder.MARGIN, 0.0)))
		add_child(RoadBuilder.build(OsmStraightProvider.straight(city.length, city.length + CityBuilder.MARGIN)))
		var builder := CityBuilder.new()
		builder.name = "City"
		add_child(builder)
		builder.build(city, roads[0].width * 0.5)
	else:
		if not speedway:
			add_child(SceneryBuilder.build(roads))
		add_child(EnvironmentBuilder.create_mountains(center, clampf(extent + 1700.0, 2400.0, 5000.0)))


func spawn_transform() -> Transform3D:
	return MapDataProvider.spawn_transform(roads[0])


## Nearest point on any road. Returns {"position", "direction", "distance", "road"}.
func closest_road(position: Vector3) -> Dictionary:
	var best := {"distance": INF}
	for road in roads:
		var candidate := road.closest(position)
		if candidate.distance < best.distance:
			best = candidate
			best["road"] = road
	return best


## A safe pose on the road next to [from], keeping the current travel direction.
func recovery_transform(from: Transform3D) -> Transform3D:
	var nearest := closest_road(from.origin)
	var direction: Vector3 = nearest.direction
	direction.y = 0.0
	direction = direction.normalized()
	if direction.dot(-from.basis.z) < 0.0:
		direction = -direction
	var road: RoadPath = nearest.road
	var right := direction.cross(Vector3.UP).normalized()
	var origin: Vector3 = nearest.position + right * road.width * 0.25 + Vector3.UP * 0.05
	return Transform3D(Basis.looking_at(direction, Vector3.UP), origin)


func _bounds() -> AABB:
	var bounds := AABB(roads[0].points[0], Vector3.ZERO)
	for road in roads:
		for point in road.points:
			bounds = bounds.expand(point)
	return bounds


func _add_ground(center: Vector3, half_size: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.2, 0.55, 0.85])
	ramp.colors = PackedColorArray([Color(0.25, 0.22, 0.12), Color(0.38, 0.30, 0.18), Color(0.48, 0.37, 0.24)])
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.uv1_scale = Vector3.ONE * (half_size * 2.0 / 90.0)
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * half_size * 2.0
	# Subdivided so lighting, fog and depth stay stable on mobile GPUs.
	mesh.subdivide_width = 64
	mesh.subdivide_depth = 64
	mesh.material = material
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = mesh
	ground.position = Vector3(center.x, -0.06, center.z)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	if city:
		ground.position.y = CityBuilder.GROUND - 0.03

	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(shape)
	add_child(body)
