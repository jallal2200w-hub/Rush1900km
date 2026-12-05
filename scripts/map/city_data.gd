class_name CityData
extends RefCounted
## The real surroundings of the road, produced by tools/osm/fetch.py from OpenStreetMap.
## "s" is metres along the road and "x" metres to the right of the driving direction.

const DEFAULT_LENGTH := 14000.0

var loaded := false
var length := DEFAULT_LENGTH
var buildings: Array = []  ## {s, x, h, p: [[along, right], ...]}
var trees := PackedVector2Array()  ## (s, x)
var green: Array[PackedVector2Array] = []  ## polygons of (s, x)
var bridges := PackedFloat32Array()  ## s of every pedestrian bridge
var milad := Vector2(7000.0, 900.0)  ## (s, x) of Milad Tower


## +1 if north (the Alborz mountains) is on the right of the driving direction, else -1.
## Milad Tower stands south of the expressway.
func north_side() -> float:
	return -1.0 if milad.y > 0.0 else 1.0


## Returns false if the file is missing or damaged.
func read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.has("buildings"):
		return false
	var data: Dictionary = parsed
	length = float(data.get("length", DEFAULT_LENGTH))
	buildings = data.get("buildings", [])
	for tree: Array in data.get("trees", []):
		trees.append(Vector2(float(tree[0]), float(tree[1])))
	for polygon: Array in data.get("green", []):
		var points := PackedVector2Array()
		for point: Array in polygon:
			points.append(Vector2(float(point[0]), float(point[1])))
		green.append(points)
	for bridge: Dictionary in data.get("footbridges", []):
		bridges.append(float(bridge.get("s", 0.0)))
	var tower: Dictionary = data.get("milad", {})
	milad = Vector2(float(tower.get("s", milad.x)), float(tower.get("x", milad.y)))
	loaded = true
	return true
