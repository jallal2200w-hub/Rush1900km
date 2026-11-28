class_name SpeedLines
extends Control
## Streaks around the screen edges that grow with the speed stage.

var _stage: int = 1
var _kmh: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_speed(kmh: float, delta: float) -> void:
	var was_visible := _stage >= 3
	_kmh = kmh
	_stage = SpeedStages.stage_for(kmh)
	_phase += delta * (1.0 + kmh / 200.0)
	if _stage >= 3 or was_visible:
		queue_redraw()


func _draw() -> void:
	if _stage < 3:
		return
	var center := size * 0.5
	var reach := center.length()
	var count := (_stage - 2) * 14
	var color := Color(SpeedStages.color_for(_stage), 0.12 + 0.06 * (_stage - 2))
	for i in count:
		var angle := fposmod(i * 2.39996, TAU)
		var travel := fposmod(_phase + i * 0.137, 1.0)
		var from := reach * (0.55 + 0.45 * travel)
		var long := reach * (0.05 + 0.12 * clampf(_kmh / 1100.0, 0.0, 1.0))
		var direction := Vector2.from_angle(angle)
		draw_line(center + direction * from, center + direction * (from + long), color, 1.5 + _stage * 0.4)
