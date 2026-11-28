class_name LapTracker
extends RefCounted
## Counts laps from accumulated forward progress, so driving back and forth
## across the start line cannot fake a lap.

var track_length: float
var laps: int = 0
var lap_time: float = 0.0
var last_lap_time: float = 0.0
var best_lap_time: float = 0.0  ## 0 means "no lap yet"
var progress: float = 0.0
var _last_s: float = 0.0


func _init(p_track_length: float, start_s: float = 0.0, p_best: float = 0.0) -> void:
	track_length = p_track_length
	progress = start_s
	_last_s = start_s
	best_lap_time = p_best


## Returns true on the tick that completes a lap.
func update(s: float, delta: float) -> bool:
	progress += wrapf(s - _last_s, -track_length * 0.5, track_length * 0.5)
	_last_s = s
	lap_time += delta
	if progress < (laps + 1) * track_length:
		return false
	laps += 1
	last_lap_time = lap_time
	if best_lap_time <= 0.0 or lap_time < best_lap_time:
		best_lap_time = lap_time
	lap_time = 0.0
	return true
