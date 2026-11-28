class_name SceneryMeshes
extends RefCounted
## Trees and flowers, built once and drawn many times.


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func material() -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.vertex_color_use_as_albedo = true
	result.roughness = 0.95
	return result


static func _finish(tool: SurfaceTool) -> ArrayMesh:
	var mesh := tool.commit()
	mesh.surface_set_material(0, material())
	return mesh


## Plane tree (chenar), cypress (sarv), pine and a young round tree.
static func trees() -> Array[ArrayMesh]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900
	var bark := Color(0.36, 0.27, 0.18)
	var result: Array[ArrayMesh] = []

	var tool := _begin()
	MeshFactory.frustum(tool, 0.0, 0.42, 3.6, 0.24, 6, Color(0.55, 0.5, 0.4), false)
	MeshFactory.blob(tool, Vector3(0.0, 5.4, 0.0), Vector3(2.7, 2.3, 2.7), Color(0.30, 0.52, 0.17), rng)
	MeshFactory.blob(tool, Vector3(1.4, 4.4, 0.5), Vector3(1.7, 1.4, 1.7), Color(0.24, 0.45, 0.14), rng)
	MeshFactory.blob(tool, Vector3(-1.2, 4.7, -0.7), Vector3(1.8, 1.5, 1.8), Color(0.36, 0.56, 0.20), rng)
	result.append(_finish(tool))

	tool = _begin()
	MeshFactory.frustum(tool, 0.0, 0.2, 1.2, 0.16, 5, bark, false)
	MeshFactory.blob(tool, Vector3(0.0, 4.3, 0.0), Vector3(0.95, 3.6, 0.95), Color(0.10, 0.30, 0.16), rng, 8, 7)
	result.append(_finish(tool))

	tool = _begin()
	MeshFactory.frustum(tool, 0.0, 0.26, 1.6, 0.2, 5, bark, false)
	for layer in 4:
		MeshFactory.frustum(tool, 1.3 + layer * 1.25, 2.3 - layer * 0.45, 3.3 + layer * 1.25, 0.0, 9,
			Color(0.11, 0.36 + layer * 0.025, 0.19), false)
	result.append(_finish(tool))

	tool = _begin()
	MeshFactory.frustum(tool, 0.0, 0.18, 1.8, 0.12, 5, bark, false)
	MeshFactory.blob(tool, Vector3(0.0, 2.7, 0.0), Vector3(1.5, 1.35, 1.5), Color(0.45, 0.62, 0.2), rng)
	result.append(_finish(tool))
	return result


## Flower clumps in several colours: leaves, stems and blossoms.
static func flowers() -> Array[ArrayMesh]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	var result: Array[ArrayMesh] = []
	var petals: Array[Color] = [Color(0.92, 0.1, 0.16), Color(1.0, 0.82, 0.1), Color(0.95, 0.42, 0.65),
		Color(0.96, 0.96, 0.92), Color(0.55, 0.28, 0.8)]
	for petal in petals:
		var tool := _begin()
		MeshFactory.blob(tool, Vector3(0.0, 0.1, 0.0), Vector3(0.75, 0.25, 0.75), Color(0.22, 0.46, 0.14), rng, 6, 3)
		for i in 7:
			var at := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.38, 0.68), rng.randf_range(-0.7, 0.7))
			MeshFactory.bar(tool, Vector3(at.x, 0.0, at.z), at, 0.05, Vector3.BACK, Color(0.2, 0.42, 0.12))
			MeshFactory.frustum(tool, at.y - 0.02, 0.17, at.y + 0.1, 0.0, 5, petal, false)
			MeshFactory.frustum(tool, at.y + 0.04, 0.06, at.y + 0.12, 0.0, 4, Color(0.98, 0.75, 0.1), false)
		result.append(_finish(tool))
	return result
