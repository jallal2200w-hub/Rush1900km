class_name Mountains
extends Node3D
## The snow-capped Alborz range along the north side of the road, with lower hills far ahead.

const ROWS := 9


func build(road_length: float, north: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5610
	_range(tool, rng, Vector3(north * 6500.0, 0.0, 9000.0), Vector3(0.0, 0.0, -(road_length + 18000.0)),
		Vector3(north, 0.0, 0.0), 4200.0, 1700.0)
	_range(tool, rng, Vector3(-9000.0, 0.0, -(road_length + 9500.0)), Vector3(18000.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -1.0), 2500.0, 650.0)
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = DistantMaterial.create(0.22)
	add_child(instance)


## A ridge from `start` along `run`, rising over `depth` metres in the `away` direction.
func _range(tool: SurfaceTool, rng: RandomNumberGenerator, start: Vector3, run: Vector3, away: Vector3,
		depth: float, height: float) -> void:
	var columns := int(run.length() / 330.0)
	var grid: Array[PackedVector3Array] = []
	for i in columns + 1:
		var along := float(i) / columns
		var crest := height * (0.72 + 0.17 * sin(along * 23.0) + 0.11 * sin(along * 61.0 + 2.0))
		var column := PackedVector3Array()
		for row in ROWS:
			var up := float(row) / (ROWS - 1)
			var rise := 0.0 if row == 0 else pow(up, 1.25) * crest * rng.randf_range(0.78, 1.16)
			var shift := rng.randf_range(-150.0, 150.0) if row > 0 else 0.0
			column.append(start + run * along + run.normalized() * shift + away * (depth * up)
				+ Vector3(0.0, rise - 5.0, 0.0))
		grid.append(column)
	for i in columns:
		for row in ROWS - 1:
			var a := grid[i][row]
			var b := grid[i + 1][row]
			var c := grid[i + 1][row + 1]
			var d := grid[i][row + 1]
			var face := -away + Vector3(0.0, 2.0, 0.0)
			MeshFactory.triangle(tool, a, b, c, face, _color((a.y + b.y + c.y) / 3.0, height, rng))
			MeshFactory.triangle(tool, a, c, d, face, _color((a.y + c.y + d.y) / 3.0, height, rng))


func _color(y: float, height: float, rng: RandomNumberGenerator) -> Color:
	var level := y / height + rng.randf_range(-0.09, 0.09)
	if level > 0.5:
		return Color(0.97, 0.93, 0.90).darkened(rng.randf_range(0.0, 0.08))
	if level > 0.38 and rng.randf() < 0.45:
		return Color(0.85, 0.80, 0.77)
	return Color(0.50, 0.37, 0.30).darkened(rng.randf_range(0.0, 0.28))
