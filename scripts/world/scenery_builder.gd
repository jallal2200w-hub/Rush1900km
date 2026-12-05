class_name SceneryBuilder
extends RefCounted
## Roadside trees and street lamps (MultiMesh: one draw call per part).

const TREE_SPACING := 3 ## road points between trees
const LAMP_SPACING := 6


static func build(roads: Array[RoadPath]) -> Node3D:
	var root := Node3D.new()
	root.name = "Scenery"
	var random := RandomNumberGenerator.new()
	random.seed = 1900
	var trees: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	for road in roads:
		for i in range(0, road.points.size(), TREE_SPACING):
			for side: float in [-1.0, 1.0]:
				var offset := road.width * 0.5 + random.randf_range(5.0, 24.0)
				var position := RoadBuilder.edge(road, i, side, offset)
				if _clear_of_roads(roads, position, 4.0):
					var size := random.randf_range(0.75, 1.5)
					var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size)
					trees.append(Transform3D(basis, position))
		for i in range(0, road.points.size(), LAMP_SPACING):
			var position := RoadBuilder.edge(road, i, 1.0, road.width * 0.5 + 1.8)
			if _clear_of_roads(roads, position, 1.2):
				var toward := road.tangent(i).cross(Vector3.UP).normalized() * -1.0
				lamps.append(Transform3D(Basis.looking_at(toward, Vector3.UP), position))

	var bark := _material(Color(0.23, 0.15, 0.1))
	var leaves := _material(Color(0.16, 0.27, 0.12))
	var metal := _material(Color(0.28, 0.3, 0.34))
	var glow := _material(Color(1.0, 0.75, 0.4))
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.66, 0.28)
	glow.emission_energy_multiplier = 2.5

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.24
	trunk.height = 1.8
	trunk.radial_segments = 6
	trunk.rings = 0
	trunk.material = bark
	root.add_child(_instances("Trunks", trunk, trees, Vector3(0, 0.9, 0)))
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.5
	crown.height = 4.2
	crown.radial_segments = 7
	crown.rings = 1
	crown.material = leaves
	root.add_child(_instances("Crowns", crown, trees, Vector3(0, 3.6, 0)))

	var pole := BoxMesh.new()
	pole.size = Vector3(0.18, 8.0, 0.18)
	pole.material = metal
	root.add_child(_instances("Poles", pole, lamps, Vector3(0, 4.0, 0)))
	var arm := BoxMesh.new()
	arm.size = Vector3(0.12, 0.12, 2.2)
	arm.material = metal
	root.add_child(_instances("Arms", arm, lamps, Vector3(0, 7.95, -1.0)))
	var head := BoxMesh.new()
	head.size = Vector3(0.4, 0.14, 0.75)
	head.material = glow
	root.add_child(_instances("LampHeads", head, lamps, Vector3(0, 7.86, -2.1)))
	return root


static func _clear_of_roads(roads: Array[RoadPath], position: Vector3, margin: float) -> bool:
	for road in roads:
		if road.closest(position).distance < road.width * 0.5 + margin:
			return false
	return true


static func _instances(node_name: String, mesh: Mesh, transforms: Array[Transform3D], offset: Vector3) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i] * Transform3D(Basis.IDENTITY, offset))
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	return instance


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
