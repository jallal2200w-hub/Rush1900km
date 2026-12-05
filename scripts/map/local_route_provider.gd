class_name LocalRouteProvider
extends MapDataProvider
## Hand-authored routes: control points in metres, smoothed with Catmull-Rom.

const SAMPLE_SPACING := 8.0

var file_path: String


func _init(path: String = "") -> void:
	file_path = path


func load_roads() -> Array[RoadPath]:
	var roads: Array[RoadPath] = []
	var data: Variant = read_json(file_path)
	if not data is Dictionary or not data.get("roads") is Array:
		last_error = "Route file is missing or invalid: %s" % file_path
		return roads
	for entry: Dictionary in data["roads"]:
		var control := PackedVector3Array()
		for point: Array in entry.get("control_points", []):
			control.append(Vector3(float(point[0]), 0.0, float(point[1])))
		var road := RoadPath.new()
		road.name = str(entry.get("name", ""))
		road.width = float(entry.get("width", 14.0))
		road.lanes = int(entry.get("lanes", 4))
		road.closed = bool(entry.get("closed", false))
		road.guardrails = bool(entry.get("guardrails", true))
		road.points = smooth(control, road.closed)
		if road.is_valid():
			roads.append(road)
	if roads.is_empty():
		last_error = "No valid road in %s" % file_path
	return roads


static func smooth(control: PackedVector3Array, closed: bool) -> PackedVector3Array:
	var count := control.size()
	if count < 3:
		return control
	var result := PackedVector3Array()
	var segments := count if closed else count - 1
	for i in segments:
		var p0 := control[posmod(i - 1, count) if closed else maxi(i - 1, 0)]
		var p1 := control[i]
		var p2 := control[(i + 1) % count]
		var p3 := control[(i + 2) % count if closed else mini(i + 2, count - 1)]
		var steps := maxi(1, ceili(p1.distance_to(p2) / SAMPLE_SPACING))
		for step in steps:
			result.append(p1.cubic_interpolate(p2, p0, p3, float(step) / steps))
	if not closed:
		result.append(control[count - 1])
	return result
