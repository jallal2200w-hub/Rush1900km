class_name OsmStraightProvider
extends MapDataProvider
## A real expressway from OpenStreetMap, unrolled into one straight road towards -Z,
## together with the mapped surroundings (see tools/osm/fetch.py).

const SPACING := 8.0
const WIDTH := 30.0
const LANES := 6

var file_path: String
var city: CityData


func _init(path: String = "") -> void:
	file_path = path


func load_roads() -> Array[RoadPath]:
	var roads: Array[RoadPath] = []
	var data := CityData.new()
	if not data.read(file_path) or data.length < 1000.0:
		last_error = "Map data is missing or invalid: %s" % file_path
		return roads
	city = data
	var road := straight(0.0, city.length)
	road.name = "همت"
	roads.append(road)
	return roads


## A straight stretch of the road between two distances.
static func straight(from_s: float, to_s: float) -> RoadPath:
	var road := RoadPath.new()
	road.width = WIDTH
	road.lanes = LANES
	var count := maxi(1, ceili((to_s - from_s) / SPACING))
	for i in count + 1:
		road.points.append(Vector3(0.0, 0.0, -lerpf(from_s, to_s, float(i) / count)))
	return road
