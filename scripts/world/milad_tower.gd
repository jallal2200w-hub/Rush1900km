class_name MiladTower
extends Node3D
## Milad Tower, 435 m, with proportions taken from a photograph: round base building with
## V-shaped struts, tapered concrete shaft with dark glass strips, lattice-clad head,
## stacked floors, dark dome and a three-step antenna mast.

const HEIGHT := 435.0
const CONCRETE := Color(0.80, 0.63, 0.43)
const BRONZE := Color(0.27, 0.17, 0.09)
const STRUT := Color(0.84, 0.62, 0.34)
const GLASS := Color(0.45, 0.29, 0.13)
const DARK := Color(0.11, 0.10, 0.10)
const MAST := Color(0.72, 0.69, 0.64)
const SIDES := 24


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_base(tool)
	_shaft(tool)
	_head(tool)
	_mast(tool)
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = DistantMaterial.create(0.07)
	add_child(instance)

	_add_architecture_lighting()
	_add_beacons()
	interior = MiladTowerInterior.new()
	interior.name = "MiladTowerInterior"
	add_child(interior)


var interior: MiladTowerInterior
var _beacons: Array[MeshInstance3D] = []
var _beacon_lights: Array[OmniLight3D] = []
var _beacon_clock := 0.0


func _process(delta: float) -> void:
	_beacon_clock += delta
	var active := fposmod(_beacon_clock, 1.4) < 0.72
	for beacon in _beacons:
		beacon.visible = active
	for lamp in _beacon_lights:
		lamp.light_energy = 0.9 if active else 0.04


## Warm architectural strips and illuminated windows make the crown readable at dusk/night.
func _add_architecture_lighting() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gold := Color(1.0, 0.58, 0.20)
	# Thin light bands around the shaft at regular intervals.
	for y: float in [42.0, 78.0, 114.0, 150.0, 186.0, 222.0]:
		var t := (y - 23.0) / 220.0
		var radius := lerpf(13.5, 9.6, t)
		MeshFactory.frustum(tool, y, radius + 0.18, y + 0.55, radius + 0.18, 32, gold, false)
	# Warm horizontal bands around the observation floors.
	for band: Array in [[284.2, 30.0], [292.0, 27.5], [300.0, 22.8], [308.5, 17.0]]:
		var y: float = band[0]
		var radius: float = band[1]
		MeshFactory.frustum(tool, y, radius, y + 0.65, radius, 32, gold, false)
	# Narrow vertical illuminated window strips around the crown.
	for i in 16:
		var angle := TAU * i / 16.0
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var across := Vector3(-sin(angle), 0.0, cos(angle))
		var low := outward * 23.4 + Vector3.UP * 286.0
		var high := outward * 17.2 + Vector3.UP * 306.0
		MeshFactory.bar(tool, low - across * 0.45, high - across * 0.3, 0.75, outward, Color(1.0, 0.72, 0.36))
	var instance := MeshInstance3D.new()
	instance.name = "MiladArchitecturalLights"
	instance.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = gold
	material.emission_enabled = true
	material.emission = gold
	material.emission_energy_multiplier = 1.35
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Aviation warning beacons on the antenna, with a soft red glow.
func _add_beacons() -> void:
	var red := Color(1.0, 0.035, 0.018)
	var material := StandardMaterial3D.new()
	material.albedo_color = red
	material.emission_enabled = true
	material.emission = red
	material.emission_energy_multiplier = 3.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for y: float in [330.0, 376.0, 404.0, 420.0, 433.5]:
		var beacon := MeshInstance3D.new()
		beacon.name = "AviationBeacon"
		var sphere := SphereMesh.new()
		sphere.radius = 1.15 if y < 400.0 else 0.9
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 10
		sphere.rings = 5
		beacon.mesh = sphere
		beacon.material_override = material
		beacon.position = Vector3(0.0, y, 0.0)
		beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beacon)
		_beacons.append(beacon)
	for y: float in [330.0, 376.0, 420.0]:
		var lamp := OmniLight3D.new()
		lamp.name = "MiladBeaconGlow"
		lamp.position = Vector3(0.0, y, 0.0)
		lamp.light_color = red
		lamp.light_energy = 0.9
		lamp.omni_range = 85.0
		lamp.shadow_enabled = false
		add_child(lamp)
		_beacon_lights.append(lamp)


func _ring(radius: float, y: float, i: float, count: int) -> Vector3:
	var angle := TAU * i / count
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)


func _base(tool: SurfaceTool) -> void:
	MeshFactory.frustum(tool, 0.0, 33.0, 14.0, 33.0, 32, BRONZE.darkened(0.2))
	for i in 24:  # V-shaped supports
		for lean: float in [-0.5, 0.5]:
			var top := _ring(41.0, 14.0, i + lean, 24)
			var foot := _ring(38.0, 0.0, i, 24)
			MeshFactory.bar(tool, foot, top, 1.5, Vector3(foot.x, 0.0, foot.z), CONCRETE)
	MeshFactory.frustum(tool, 14.0, 43.5, 17.5, 43.5, 32, CONCRETE.lightened(0.15))
	MeshFactory.frustum(tool, 17.5, 38.0, 20.5, 38.0, 32, BRONZE)
	MeshFactory.frustum(tool, 20.5, 41.0, 23.0, 36.0, 32, CONCRETE)


func _shaft(tool: SurfaceTool) -> void:
	MeshFactory.frustum(tool, 23.0, 13.5, 243.0, 9.6, 8, CONCRETE)
	for face in 4:  # dark glass lift strips, one on every other face of the octagon
		var angle := TAU * face / 4.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var across := Vector3(-sin(angle), 0.0, cos(angle))
		var low := out * (13.5 * 0.924 + 0.25) + Vector3(0.0, 28.0, 0.0)
		var high := out * (9.75 * 0.924 + 0.25) + Vector3(0.0, 232.0, 0.0)
		MeshFactory.quad(tool, low - across * 3.0, low + across * 3.0, high + across * 2.2,
			high - across * 2.2, out, Color(0.10, 0.13, 0.12))
		for level in 20:
			var t := (level + 0.5) / 20.0
			var middle := low.lerp(high, t) + out * 0.12
			MeshFactory.bar(tool, middle - across * 2.4, middle + across * 2.4, 0.7, out, Color(0.35, 0.40, 0.36))


func _head(tool: SurfaceTool) -> void:
	MeshFactory.frustum(tool, 243.0, 10.0, 251.0, 13.0, SIDES, CONCRETE)
	MeshFactory.frustum(tool, 251.0, 13.0, 279.0, 29.0, SIDES, BRONZE)
	for i in 12:  # diagonal lattice around the inverted cone
		for lean: float in [-1.0, 1.0]:
			var a := _ring(13.7, 251.0, i, 12)
			var b := _ring(21.8, 265.0, i + lean * 0.5, 12)
			var c := _ring(30.0, 279.0, i + lean, 12)
			MeshFactory.bar(tool, a, b, 1.1, Vector3(a.x + b.x, -4.0, a.z + b.z), STRUT)
			MeshFactory.bar(tool, b, c, 1.1, Vector3(b.x + c.x, -4.0, b.z + c.z), STRUT)
	MeshFactory.frustum(tool, 264.4, 22.2, 265.8, 23.0, SIDES, STRUT, false)
	MeshFactory.frustum(tool, 279.0, 31.5, 283.0, 31.5, SIDES, CONCRETE)
	var y := 283.0
	for floor_data: Array in [[28.0, 8.5], [23.5, 7.0], [17.5, 5.5]]:
		var radius: float = floor_data[0]
		var tall: float = floor_data[1]
		MeshFactory.frustum(tool, y, radius, y + tall - 1.4, radius * 0.97, SIDES, GLASS)
		MeshFactory.frustum(tool, y + tall * 0.42, radius + 0.5, y + tall * 0.42 + 0.6, radius + 0.5, SIDES, STRUT)
		MeshFactory.frustum(tool, y + tall - 1.4, radius + 1.2, y + tall, radius + 0.4, SIDES, CONCRETE)
		for i in SIDES:
			var foot := _ring(radius + 0.35, y, i, SIDES)
			MeshFactory.bar(tool, foot, foot * Vector3(0.975, 1.0, 0.975) + Vector3(0.0, tall - 1.4, 0.0),
				0.5, Vector3(foot.x, 0.0, foot.z), CONCRETE)
		y += tall
	MeshFactory.frustum(tool, y, 12.5, y + 2.5, 12.0, SIDES, CONCRETE)
	var dome := [[306.5, 11.5], [310.0, 10.8], [313.5, 9.0], [316.5, 6.2], [318.5, 3.0]]
	for i in range(1, dome.size()):
		MeshFactory.frustum(tool, dome[i - 1][0], dome[i - 1][1], dome[i][0], dome[i][1], SIDES, DARK)


func _mast(tool: SurfaceTool) -> void:
	MeshFactory.frustum(tool, 318.0, 3.1, 376.0, 2.4, 10, MAST)
	MeshFactory.frustum(tool, 376.0, 1.8, 404.0, 1.4, 8, MAST)
	MeshFactory.frustum(tool, 404.0, 0.8, HEIGHT, 0.35, 6, MAST.darkened(0.25))
	for y: float in [330.0, 345.0, 360.0, 376.0, 390.0, 404.0, 416.0]:
		var radius := 4.0 if y <= 376.0 else 2.4
		MeshFactory.frustum(tool, y - 0.5, radius, y + 0.5, radius, 10, BRONZE.lightened(0.2))
