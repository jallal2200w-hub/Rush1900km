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
