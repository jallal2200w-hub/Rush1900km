class_name SkidMarks
extends MultiMeshInstance3D
## Black tyre marks left on the road while braking hard or swerving at speed.
## The oldest marks are reused when all are taken.

const CAPACITY := 1400
const REAR := 1.45
const TRACK := 0.84

var car: CarController
var count := 0
var _next := 0
var _last: Array[Vector3] = []


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.34, 1.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.005, 0.005, 0.005, 0.82)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material = material
	var marks := MultiMesh.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.mesh = plane
	marks.instance_count = CAPACITY
	marks.visible_instance_count = 0
	# Marks can be anywhere along the road, so they are never culled as a group.
	marks.custom_aabb = AABB(Vector3(-40.0, -1.0, -40000.0), Vector3(80.0, 3.0, 80000.0))
	multimesh = marks
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func skidding() -> bool:
	if car == null:
		return false
	return (car.braking and absf(car.speed) > 12.0) or (absf(car.steering) > 0.85 and absf(car.speed) > 60.0)


## Starts a new mark instead of joining to the previous position (after a teleport).
func lift() -> void:
	_last.clear()


func clear() -> void:
	lift()
	count = 0
	_next = 0
	multimesh.visible_instance_count = 0


func _physics_process(_delta: float) -> void:
	if not skidding():
		lift()
		return
	var pose := car.global_transform
	var wheels: Array[Vector3] = []
	for side: float in [-TRACK, TRACK]:
		var at := pose * Vector3(side, 0.0, REAR)
		at.y = 0.025
		wheels.append(at)
	if _last.size() == wheels.size():
		for i in wheels.size():
			_add(_last[i], wheels[i])
	_last = wheels


func _add(from: Vector3, to: Vector3) -> void:
	var span := to - from
	var long := span.length()
	if long < 0.05 or long > 40.0:
		return
	var turned := Basis(Vector3.UP, atan2(span.x, span.z)) * Basis.from_scale(Vector3(1.0, 1.0, long))
	multimesh.set_instance_transform(_next, Transform3D(turned, (from + to) * 0.5))
	_next = (_next + 1) % CAPACITY
	count = mini(count + 1, CAPACITY)
	multimesh.visible_instance_count = count
