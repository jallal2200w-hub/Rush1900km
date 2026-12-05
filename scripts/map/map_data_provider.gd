class_name MapDataProvider
extends RefCounted
## Base class of every map source. The world only talks to this interface, so a
## real Tehran map can replace the test circuit by editing data/maps/active_map.json.

const ACTIVE_MAP := "res://data/maps/active_map.json"

var display_name: String = ""
## Credit line that must be shown on screen (e.g. OpenStreetMap), may be empty.
var attribution: String = ""
var last_error: String = ""


## Override in subclasses. Returns an empty array and sets [last_error] on failure.
func load_roads() -> Array[RoadPath]:
	last_error = "load_roads() is not implemented"
	return []


## Where the car starts: on the first road, facing along it, in the right-hand lane.
static func spawn_transform(road: RoadPath) -> Transform3D:
	var direction := road.tangent(0)
	direction.y = 0.0
	direction = direction.normalized()
	var right := direction.cross(Vector3.UP).normalized()
	var origin := road.points[0] + right * (road.width * 0.25) + Vector3.UP * 0.05
	return Transform3D(Basis.looking_at(direction, Vector3.UP), origin)


static func create_from_config(config_path: String = ACTIVE_MAP) -> MapDataProvider:
	var config: Variant = read_json(config_path)
	if not config is Dictionary:
		push_error("Invalid map config: %s" % config_path)
		return null
	var provider: MapDataProvider
	match str(config.get("provider", "")):
		"local_route":
			provider = LocalRouteProvider.new(str(config.get("file", "")))
		"geojson":
			provider = GeoJsonMapProvider.new(
				str(config.get("file", "")),
				float(config.get("origin_lat", GeoProjection.TEHRAN_LAT)),
				float(config.get("origin_lon", GeoProjection.TEHRAN_LON)))
		"osm_straight":
			provider = OsmStraightProvider.new(str(config.get("file", "")))
		"speedway":
			provider = SpeedwayProvider.new()
		_:
			push_error("Unknown map provider in %s" % config_path)
			return null
	provider.display_name = str(config.get("name", ""))
	provider.attribution = str(config.get("attribution", ""))
	return provider


static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))
