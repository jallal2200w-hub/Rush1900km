class_name RoadPath
extends RefCounted
## One drivable road as a centerline polyline in local metres (X = east, -Z = north).

var name: String = ""
var points := PackedVector3Array()
var width: float = 14.0
var lanes: int = 4
var closed: bool = false
var guardrails: bool = true


func is_valid() -> bool:
	return points.size() >= (3 if closed else 2) and width > 0.0


func length() -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	if closed and points.size() > 2:
		total += points[points.size() - 1].distance_to(points[0])
	return total


## Unit direction of travel at point [index].
func tangent(index: int) -> Vector3:
	var count := points.size()
	var previous := index - 1
	var next := index + 1
	if closed:
		previous = posmod(previous, count)
		next = posmod(next, count)
	else:
		previous = maxi(previous, 0)
		next = mini(next, count - 1)
	return (points[next] - points[previous]).normalized()


## Closest position on the centerline. Returns {"position", "direction", "distance"}.
func closest(position: Vector3) -> Dictionary:
	var best := {"position": Vector3.ZERO, "direction": Vector3.FORWARD, "distance": INF}
	var segments := points.size() if closed else points.size() - 1
	for i in segments:
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var candidate := Geometry3D.get_closest_point_to_segment(position, a, b)
		var distance := Vector2(candidate.x - position.x, candidate.z - position.z).length()
		if distance < best.distance:
			best = {"position": candidate, "direction": (b - a).normalized(), "distance": distance}
	return best
