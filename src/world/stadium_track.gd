class_name StadiumTrack
extends RefCounted
## Test circuit: two long straights joined by two left-hand semicircles.
## Ground coordinates are Vector2(x, z). "s" is the distance along the centre line
## and "lateral" is the offset from it (positive = right of the driving direction).

var straight: float
var radius: float
var half_width: float


func _init(p_straight: float = 7000.0, p_radius: float = 600.0, p_half_width: float = 20.0) -> void:
	straight = p_straight
	radius = p_radius
	half_width = p_half_width


func length() -> float:
	return 2.0 * straight + TAU * radius


## Start distance of the first turn, the back straight and the second turn.
func section_starts() -> PackedFloat32Array:
	var turn := PI * radius
	return PackedFloat32Array([straight, straight + turn, 2.0 * straight + turn])


func is_turn(s: float) -> bool:
	var d := fposmod(s, length())
	var starts := section_starts()
	return (d >= starts[0] and d < starts[1]) or d >= starts[2]


## Metres until the next turn begins; 0 while inside a turn.
func distance_to_turn(s: float) -> float:
	var d := fposmod(s, length())
	if is_turn(d):
		return 0.0
	var starts := section_starts()
	return (starts[0] - d) if d < starts[0] else (starts[2] - d)


static func right_of(tangent: Vector2) -> Vector2:
	return Vector2(-tangent.y, tangent.x)


func tangent_at(s: float) -> Vector2:
	var d := fposmod(s, length())
	var starts := section_starts()
	if d < starts[0]:
		return Vector2(0.0, -1.0)
	if d < starts[1]:
		var a := (d - starts[0]) / radius
		return Vector2(-sin(a), -cos(a))
	if d < starts[2]:
		return Vector2(0.0, 1.0)
	var b := (d - starts[2]) / radius
	return Vector2(sin(b), cos(b))


func point_at(s: float, lateral: float = 0.0) -> Vector2:
	var d := fposmod(s, length())
	var half := straight * 0.5
	var starts := section_starts()
	if d < starts[0]:
		return Vector2(radius + lateral, half - d)
	if d < starts[1]:
		var a := (d - starts[0]) / radius
		return Vector2(0.0, -half) + Vector2(cos(a), -sin(a)) * (radius + lateral)
	if d < starts[2]:
		return Vector2(-(radius + lateral), -half + (d - starts[1]))
	var b := (d - starts[2]) / radius
	return Vector2(0.0, half) + Vector2(-cos(b), sin(b)) * (radius + lateral)


## Nearest centre-line position of a ground point, as Vector2(s, lateral).
func project(point: Vector2) -> Vector2:
	var half := straight * 0.5
	var starts := section_starts()
	if point.y < -half:
		var d1 := point - Vector2(0.0, -half)
		return Vector2(starts[0] + atan2(-d1.y, d1.x) * radius, d1.length() - radius)
	if point.y > half:
		var d2 := point - Vector2(0.0, half)
		return Vector2(fposmod(starts[2] + atan2(d2.y, -d2.x) * radius, length()), d2.length() - radius)
	if point.x >= 0.0:
		return Vector2(fposmod(half - point.y, length()), point.x - radius)
	return Vector2(starts[1] + point.y + half, -point.x - radius)
