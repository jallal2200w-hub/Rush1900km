class_name GeoJsonMapProvider
extends MapDataProvider
## Reads road LineStrings from GeoJSON (for example an OpenStreetMap export of
## Tehran). Recognised properties: name, highway, lanes, width.

const DEFAULT_LANES := {"motorway": 4, "trunk": 4, "primary": 3, "secondary": 2, "tertiary": 2}
const LANE_WIDTH := 3.5

var file_path: String
var origin_lat: float
var origin_lon: float


func _init(path: String = "", lat: float = GeoProjection.TEHRAN_LAT, lon: float = GeoProjection.TEHRAN_LON) -> void:
	file_path = path
	origin_lat = lat
	origin_lon = lon


func load_roads() -> Array[RoadPath]:
	var roads: Array[RoadPath] = []
	var data: Variant = read_json(file_path)
	if not data is Dictionary or not data.get("features") is Array:
		last_error = "GeoJSON file is missing or invalid: %s" % file_path
		return roads
	for feature: Variant in data["features"]:
		if not feature is Dictionary or not feature.get("geometry") is Dictionary:
			continue
		var geometry: Dictionary = feature["geometry"]
		if geometry.get("type") != "LineString":
			continue
		var properties: Dictionary = feature["properties"] if feature.get("properties") is Dictionary else {}
		var road := RoadPath.new()
		road.name = str(properties.get("name", ""))
		var highway := str(properties.get("highway", ""))
		road.lanes = maxi(1, str(properties.get("lanes", DEFAULT_LANES.get(highway, 2))).to_int())
		var width := str(properties.get("width", "")).to_float()
		road.width = width if width > 0.0 else road.lanes * LANE_WIDTH
		# Real road networks have junctions, so walls are off until junctions are built.
		road.guardrails = false
		for coordinate: Array in geometry.get("coordinates", []):
			# GeoJSON order is [longitude, latitude].
			var point := GeoProjection.to_local(float(coordinate[1]), float(coordinate[0]), origin_lat, origin_lon)
			if road.points.is_empty() or road.points[road.points.size() - 1].distance_to(point) > 0.5:
				road.points.append(point)
		if road.is_valid():
			roads.append(road)
	if roads.is_empty():
		last_error = "No LineString road found in %s" % file_path
		return roads
	# The longest road comes first: the car spawns on it.
	roads.sort_custom(func(a: RoadPath, b: RoadPath) -> bool: return a.length() > b.length())
	return roads
