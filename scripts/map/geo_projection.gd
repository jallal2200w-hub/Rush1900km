class_name GeoProjection
extends RefCounted
## Equirectangular projection around a local origin. Accurate to well under 1 %
## over a city the size of Tehran. X = east, -Z = north, units = metres.

## Azadi Square, used as the default world origin.
const TEHRAN_LAT := 35.6997
const TEHRAN_LON := 51.3381
const EARTH_RADIUS := 6378137.0


static func to_local(lat: float, lon: float, origin_lat: float = TEHRAN_LAT, origin_lon: float = TEHRAN_LON) -> Vector3:
	var east := deg_to_rad(lon - origin_lon) * EARTH_RADIUS * cos(deg_to_rad(origin_lat))
	var north := deg_to_rad(lat - origin_lat) * EARTH_RADIUS
	return Vector3(east, 0.0, -north)
