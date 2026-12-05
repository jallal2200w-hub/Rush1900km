class_name MeshFactory
extends RefCounted
## Small helpers for building low-poly meshes. Godot treats clockwise triangles
## as front faces, so the outward normal of (a, b, c) is (c - a) x (b - a).


## Adds a flat triangle whose front faces towards `outward`.
static func triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		outward: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a)
	var second := b
	var third := c
	if normal.dot(outward) < 0.0:
		second = c
		third = b
		normal = -normal
	normal = normal.normalized()
	for vertex: Vector3 in [a, second, third]:
		tool.set_color(color)
		tool.set_normal(normal)
		tool.add_vertex(vertex)


static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		outward: Vector3, color: Color) -> void:
	triangle(tool, a, b, c, outward, color)
	triangle(tool, a, c, d, outward, color)


## Extrudes a convex side profile of (z, y) points to the given width along X.
static func extrude(profile: PackedVector2Array, width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector2.ZERO
	for point in profile:
		middle += point / profile.size()
	var half := width * 0.5
	for i in profile.size():
		var p := profile[i]
		var q := profile[(i + 1) % profile.size()]
		var edge_middle := (p + q) * 0.5 - middle
		quad(tool, Vector3(-half, p.y, p.x), Vector3(half, p.y, p.x), Vector3(half, q.y, q.x),
			Vector3(-half, q.y, q.x), Vector3(0.0, edge_middle.y, edge_middle.x), Color.WHITE)
		for side: float in [-half, half]:
			triangle(tool, Vector3(side, middle.y, middle.x), Vector3(side, p.y, p.x),
				Vector3(side, q.y, q.x), Vector3(side, 0.0, 0.0), Color.WHITE)
	return tool.commit()


## Square pyramid used for tree crowns.
static func pyramid(tool: SurfaceTool, base_y: float, half: float, height: float, color: Color) -> void:
	var top := Vector3(0.0, base_y + height, 0.0)
	var corners: Array[Vector3] = [
		Vector3(-half, base_y, -half), Vector3(half, base_y, -half),
		Vector3(half, base_y, half), Vector3(-half, base_y, half),
	]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		triangle(tool, a, b, top, (a + b) * 0.5 + Vector3(0.0, half, 0.0), color)


## Box between two opposite corners (the bottom face is left out).
static func box(tool: SurfaceTool, low: Vector3, high: Vector3, color: Color) -> void:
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
		quad(tool, a, p[face[1]], c, p[face[3]], (a + c) * 0.5 - middle, color)


## Round tapered section from (y0, radius r0) to (y1, radius r1) around the Y axis.
static func frustum(tool: SurfaceTool, y0: float, r0: float, y1: float, r1: float, sides: int,
		color: Color, closed: bool = true) -> void:
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		var b := TAU * (i + 1.5) / sides
		var da := Vector3(cos(a), 0.0, sin(a))
		var db := Vector3(cos(b), 0.0, sin(b))
		var outward := da + db
		var low_a := da * r0 + Vector3(0.0, y0, 0.0)
		var low_b := db * r0 + Vector3(0.0, y0, 0.0)
		var high_a := da * r1 + Vector3(0.0, y1, 0.0)
		var high_b := db * r1 + Vector3(0.0, y1, 0.0)
		if r1 > 0.0:
			quad(tool, low_a, low_b, high_b, high_a, outward, color)
		else:
			triangle(tool, low_a, low_b, high_a, outward + Vector3.UP, color)
		if closed:
			if r1 > 0.0:
				triangle(tool, Vector3(0.0, y1, 0.0), high_a, high_b, Vector3.UP, color)
			triangle(tool, Vector3(0.0, y0, 0.0), low_a, low_b, Vector3.DOWN, color)


## A thin flat strip from a to b, facing `outward`.
static func bar(tool: SurfaceTool, a: Vector3, b: Vector3, width: float, outward: Vector3, color: Color) -> void:
	var side := (b - a).cross(outward).normalized() * width * 0.5
	quad(tool, a - side, a + side, b + side, b - side, outward, color)


## Irregular rounded leaf mass, with a slightly different shade on every face.
static func blob(tool: SurfaceTool, center: Vector3, radii: Vector3, color: Color,
		rng: RandomNumberGenerator, segments: int = 7, rings: int = 5) -> void:
	var grid: Array[PackedVector3Array] = []
	for r in rings + 1:
		var polar := PI * r / rings
		var row := PackedVector3Array()
		for i in segments:
			var turn := TAU * (i + 0.5 * (r % 2)) / segments
			var swell := 1.0 if r == 0 or r == rings else rng.randf_range(0.78, 1.18)
			var unit := Vector3(sin(polar) * cos(turn), cos(polar), sin(polar) * sin(turn))
			row.append(center + unit * radii * swell)
		grid.append(row)
	for r in rings:
		for i in segments:
			var j := (i + 1) % segments
			var a := grid[r][i]
			var b := grid[r][j]
			var c := grid[r + 1][j]
			var d := grid[r + 1][i]
			var outward := (a + b + c + d) * 0.25 - center
			var shade := color.darkened(rng.randf_range(0.0, 0.22))
			if r > 0:
				triangle(tool, a, b, c, outward, shade)
			if r < rings - 1:
				triangle(tool, a, c, d, outward, shade.lightened(0.06))
