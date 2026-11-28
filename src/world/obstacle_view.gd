class_name ObstacleView
extends Node3D
## Draws the obstacles and knocks them away when hit.

const VIEW_DISTANCE := 800.0

var _field: ObstacleField
var _nodes: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _tweens: Dictionary = {}


func build(track: StadiumTrack, field: ObstacleField) -> void:
	_field = field
	var cone := CylinderMesh.new()
	cone.top_radius = 0.08
	cone.bottom_radius = 0.7
	cone.height = 1.6
	cone.radial_segments = 10
	cone.rings = 1
	var barrier := BoxMesh.new()
	barrier.size = Vector3(3.8, 1.3, 0.9)
	var band := BoxMesh.new()
	band.size = Vector3(3.84, 0.3, 0.94)
	var orange := _material(Color(1.0, 0.4, 0.02))
	var red := _material(Color(0.85, 0.08, 0.05))
	var white := _material(Color(0.97, 0.97, 0.97))
	for i in field.positions.size():
		var root := Node3D.new()
		var heading := CarModel.yaw_from_forward(track.tangent_at(field.distances[i]))
		var at := Vector3(field.positions[i].x, 0.0, field.positions[i].y)
		root.transform = Transform3D(Basis(Vector3.UP, heading), at)
		if field.kinds[i] == ObstacleField.Kind.CONE:
			_part(root, cone, orange, 0.8)
		else:
			_part(root, barrier, red, 0.65)
			_part(root, band, white, 0.75)
		add_child(root)
		_nodes.append(root)
		_homes.append(root.transform)


func knock(index: int, push: Vector2) -> void:
	var node := _nodes[index]
	var target := node.position + Vector3(push.x, 0.0, push.y) * 14.0 + Vector3(randf_range(-5.0, 5.0), 7.0, 0.0)
	var tween := create_tween().set_parallel()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(node, "position", target, 0.5)
	tween.tween_property(node, "rotation", node.rotation + Vector3(5.0, 3.0, 4.0), 0.5)
	tween.chain().tween_callback(node.hide)
	_tweens[index] = tween


## Shows the obstacles of a new session that uses the same layout.
func show_field(field: ObstacleField) -> void:
	_field = field
	restore()


func restore() -> void:
	for tween: Tween in _tweens.values():
		tween.kill()
	_tweens.clear()
	for i in _nodes.size():
		_nodes[i].transform = _homes[i]
		_nodes[i].visible = _field.active[i]
		_nodes[i].reset_physics_interpolation()


func _part(parent: Node3D, mesh: Mesh, material: Material, height: float) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position.y = height
	instance.visibility_range_end = VIEW_DISTANCE
	parent.add_child(instance)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	return material
