class_name SpeedwayProvider
extends MapDataProvider
## A quiet, straight high-speed road with no city traffic or roadside props.

const ROAD_LENGTH := 30000.0
const ROAD_WIDTH := 36.0
const POINT_SPACING := 12.0

func load_roads() -> Array[RoadPath]:
	var road := RoadPath.new()
	road.name = "آزادراه سرعت ۱۹۰۰"
	road.width = ROAD_WIDTH
	road.lanes = 6
	road.guardrails = true
	var segments := int(ceil(ROAD_LENGTH / POINT_SPACING))
	for i in range(segments + 1):
		road.points.append(Vector3(0.0, 0.0, -ROAD_LENGTH * float(i) / segments))
	return [road]
