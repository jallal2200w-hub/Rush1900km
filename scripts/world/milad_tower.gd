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
