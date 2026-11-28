class_name ObstacleField
extends RefCounted
## Knock-over obstacles on the road. Collision is tested along the whole path the car
## covered in a tick, so nothing is skipped even at 1100 km/h.

enum Kind { CONE, BARRIER }

const RADIUS := { Kind.CONE: 0.8, Kind.BARRIER: 2.0 }
## Fraction of speed kept after hitting each kind.
const SPEED_KEPT := { Kind.CONE: 0.85, Kind.BARRIER: 0.35 }
const LANES: Array[float] = [-12.0, 0.0, 12.0]

var positions := PackedVector2Array()
var kinds := PackedInt32Array()
var distances := PackedFloat32Array()  ## s of each obstacle
var active: Array[bool] = []


func add(track: StadiumTrack, s: float, lateral: float, kind: Kind) -> void:
	positions.append(track.point_at(s, lateral))
	kinds.append(kind)
	distances.append(fposmod(s, track.length()))
	active.append(true)


## Fixed layout. The first straight stays mostly clear for top-speed runs, and the
## corridors at lateral +6 and -6 are always free.
static func create_default(track: StadiumTrack) -> ObstacleField:
	var field := ObstacleField.new()
	for i in 6:
		var side := -12.0 if i % 2 == 0 else 12.0
		field.add(track, 220.0 + i * 70.0, side, Kind.CONE)
	var starts := track.section_starts()
	var turn := PI * track.radius
	for i in 8:
		field.add(track, starts[0] + turn * (i + 1) / 9.0, LANES[i % 3], Kind.CONE)
		field.add(track, starts[2] + turn * (i + 1) / 9.0, LANES[(i + 1) % 3], Kind.CONE)
	var s := starts[1] + 500.0
	var index := 0
	while s < starts[2] - 1100.0:
		var kind := Kind.BARRIER if index % 3 == 2 else Kind.CONE
		field.add(track, s, LANES[index % 3], kind)
		field.add(track, s + 60.0, LANES[(index + 1) % 3], Kind.CONE)
		s += 320.0
		index += 1
	return field


## Deactivates and returns the obstacles touched while moving from one point to another.
func collide(from: Vector2, to: Vector2, car_radius: float) -> PackedInt32Array:
	var hits := PackedInt32Array()
	for i in positions.size():
		if not active[i]:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(positions[i], from, to)
		if closest.distance_to(positions[i]) <= float(RADIUS[kinds[i]]) + car_radius:
			active[i] = false
			hits.append(i)
	return hits


func reset() -> void:
	active.fill(true)
