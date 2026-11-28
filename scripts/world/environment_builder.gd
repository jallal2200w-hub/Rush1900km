class_name EnvironmentBuilder
extends RefCounted
## Sunset sky, sun, fog and the distant mountain ring.


static func create_environment() -> WorldEnvironment:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.008
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 0.72, 1.0])
	ramp.colors = PackedColorArray([Color.BLACK, Color.BLACK, Color(0.38, 0.19, 0.16), Color(0.65, 0.42, 0.34)])
	var clouds := NoiseTexture2D.new()
	clouds.width = 1024
	clouds.height = 512
	clouds.seamless = true
	clouds.noise = noise
	clouds.color_ramp = ramp

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.16, 0.25, 0.52)
	sky_material.sky_horizon_color = Color(0.96, 0.60, 0.42)
	sky_material.sky_curve = 0.13
	sky_material.sky_cover = clouds
	sky_material.sky_cover_modulate = Color(1.0, 0.85, 0.8, 0.85)
	sky_material.ground_horizon_color = Color(0.72, 0.48, 0.38)
	sky_material.ground_bottom_color = Color(0.16, 0.12, 0.11)
	sky_material.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.86, 0.57, 0.45)
	environment.fog_density = 0.00075
	environment.fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.name = "Environment"
	node.environment = environment
	return node


static func create_sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	# Low evening sun in the west-north-west.
	sun.rotation_degrees = Vector3(-17.0, -62.0, 0.0)
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	return sun


## A ring of snow-capped mountains around [center]; Alborz-like heights to the north.
static func create_mountains(center: Vector3, radius: float) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.seed = 1900
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 220
	var points: Array[Dictionary] = []
	for i in steps + 1:
		var angle := TAU * (i % steps) / steps
		var direction := Vector3(sin(angle), 0.0, -cos(angle))
		var north := clampf(-direction.z, 0.0, 1.0)
		var ridge := noise.get_noise_2d(direction.x * 90.0, direction.z * 90.0) * 0.5 + 0.5
		var height := radius * (0.025 + north * 0.1) * (0.35 + ridge * 1.3)
		points.append({
			"base": center + direction * radius * 0.96 + Vector3.DOWN * 5.0,
			"middle": center + direction * radius + Vector3.UP * height * 0.62,
			"top": center + direction * radius * 1.04 + Vector3.UP * height,
			"snow": smoothstep(radius * 0.08, radius * 0.14, height)})
	var foot := Color(0.34, 0.22, 0.27)
	var rock := Color(0.30, 0.25, 0.40)
	for i in steps:
		var a := points[i]
		var b := points[i + 1]
		var top_a := rock.lerp(Color(0.95, 0.86, 0.9), a.snow)
		var top_b := rock.lerp(Color(0.95, 0.86, 0.9), b.snow)
		_triangle(surface, [a.base, b.base, b.middle], [foot, foot, rock])
		_triangle(surface, [a.base, b.middle, a.middle], [foot, rock, rock])
		_triangle(surface, [a.middle, b.middle, b.top], [rock, rock, top_b])
		_triangle(surface, [a.middle, b.top, a.top], [rock, top_b, top_a])
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	surface.set_material(material)
	var instance := MeshInstance3D.new()
	instance.name = "Mountains"
	instance.mesh = surface.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _triangle(surface: SurfaceTool, vertices: Array, colors: Array) -> void:
	for i in 3:
		surface.set_color(colors[i])
		surface.add_vertex(vertices[i])
