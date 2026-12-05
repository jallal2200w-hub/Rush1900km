class_name DayNightCycle
extends Node
## Smooth, lightweight day/night cycle for the Tehran driving world.

const CYCLE_SECONDS := 360.0
const START_PHASE := 0.34

var environment_node: WorldEnvironment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var elapsed := 0.0
var sky_material: ProceduralSkyMaterial
var _street_lights: Array[OmniLight3D] = []
var _vehicle_headlights: Array[SpotLight3D] = []


func setup(world_environment: WorldEnvironment, sun_light: DirectionalLight3D) -> void:
	environment_node = world_environment
	sun = sun_light
	var sky := environment_node.environment.sky
	if sky and sky.sky_material is ProceduralSkyMaterial:
		sky_material = sky.sky_material as ProceduralSkyMaterial
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-35.0, 118.0, 0.0)
	moon.light_color = Color(0.48, 0.60, 0.88)
	moon.light_energy = 0.0
	moon.shadow_enabled = false
	add_child(moon)
	_apply_cycle()


func _process(delta: float) -> void:
	if not is_instance_valid(environment_node) or not is_instance_valid(sun):
		return
	elapsed = fposmod(elapsed + delta, CYCLE_SECONDS)
	_apply_cycle()


func _apply_cycle() -> void:
	var phase := fposmod(START_PHASE + elapsed / CYCLE_SECONDS, 1.0)
	# 0.25 is sunrise, 0.5 noon, 0.75 sunset, 0.0 midnight.
	var daylight := clampf((sin((phase - 0.25) * TAU) + 0.12) / 1.12, 0.0, 1.0)
	daylight = smoothstep(0.02, 0.92, daylight)
	# CityBuilder adds the lights after this node is set up; collect them on the first frame.
	if _street_lights.is_empty():
		for node in get_tree().get_nodes_in_group("street_lights"):
			if node is OmniLight3D:
				_street_lights.append(node as OmniLight3D)
	if _vehicle_headlights.is_empty():
		for node in get_tree().get_nodes_in_group("vehicle_headlights"):
			if node is SpotLight3D:
				_vehicle_headlights.append(node as SpotLight3D)
	var night_factor := 1.0 - smoothstep(0.08, 0.42, daylight)
	for street_light in _street_lights:
		if is_instance_valid(street_light):
			street_light.light_energy = 1.35 * night_factor
	for headlight in _vehicle_headlights:
		if is_instance_valid(headlight):
			headlight.light_energy = 2.8 * night_factor
	var dawn := 1.0 - smoothstep(0.20, 0.34, absf(phase - 0.25))
	var dusk := 1.0 - smoothstep(0.20, 0.34, absf(phase - 0.75))
	var horizon := Color(0.035, 0.055, 0.13).lerp(Color(0.98, 0.48, 0.28), maxf(dawn, dusk) * 0.8)
	horizon = horizon.lerp(Color(0.55, 0.72, 0.95), daylight)
	var zenith := Color(0.008, 0.015, 0.055).lerp(Color(0.18, 0.38, 0.72), daylight)
	if sky_material:
		sky_material.sky_top_color = zenith
		sky_material.sky_horizon_color = horizon
		sky_material.ground_horizon_color = horizon.darkened(0.35)
		sky_material.ground_bottom_color = Color(0.008, 0.012, 0.025).lerp(Color(0.18, 0.15, 0.13), daylight)
		sky_material.sun_angle_max = lerpf(3.0, 18.0, daylight)
	var environment := environment_node.environment
	environment.ambient_light_energy = lerpf(0.12, 0.9, daylight)
	environment.ambient_light_color = Color(0.42, 0.50, 0.78).lerp(Color(1.0, 0.91, 0.80), daylight)
	environment.fog_light_color = horizon.lerp(Color(0.68, 0.73, 0.82), daylight)
	environment.fog_density = lerpf(0.00095, 0.00055, daylight)
	sun.rotation_degrees = Vector3(lerpf(18.0, -48.0, phase), -62.0, 0.0)
	sun.light_color = Color(1.0, 0.55, 0.34).lerp(Color(1.0, 0.91, 0.76), daylight)
	sun.light_energy = lerpf(0.0, 1.35, daylight)
	moon.rotation_degrees = Vector3(sun.rotation_degrees.x + 180.0, 118.0, 0.0)
	moon.light_energy = lerpf(0.32, 0.0, daylight)
