class_name StageDialGauge
extends SpeedGauge
## Round dial split into six coloured speed stages with a continuous digital readout.

const FONT: Font = preload("res://assets/fonts/DejaVuSans-Bold.ttf")
const START_ANGLE := PI * 0.75
const SWEEP := PI * 1.5


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 4.0
	var stage := SpeedStages.stage_for(speed_kmh)
	var color := SpeedStages.color_for(stage)
	var fraction := SpeedStages.dial_fraction(speed_kmh)
	draw_circle(center, radius, Color(0.03, 0.05, 0.09, 0.78))
	draw_arc(center, radius, 0.0, TAU, 64, Color(color, 0.5 + 0.08 * stage), 2.0 + stage, true)
	var segment := SWEEP / SpeedStages.COUNT
	for i in SpeedStages.COUNT:
		var from := START_ANGLE + segment * i + 0.015
		var to := START_ANGLE + segment * (i + 1) - 0.015
		var tint := SpeedStages.COLORS[i]
		draw_arc(center, radius - 18.0, from, to, 12, Color(tint, 0.25), 14.0, true)
		var lit := minf(to, START_ANGLE + SWEEP * fraction)
		if lit > from:
			draw_arc(center, radius - 18.0, from, lit, 12, tint, 14.0, true)
	for i in SpeedStages.LIMITS.size():
		var angle := START_ANGLE + segment * i
		var at := center + Vector2.from_angle(angle) * (radius - 42.0)
		_text(PersianText.number(int(SpeedStages.LIMITS[i])), at + Vector2(0.0, 5.0), 15, Color(1, 1, 1, 0.8))
	var needle := Vector2.from_angle(START_ANGLE + SWEEP * fraction)
	draw_line(center + needle * (radius - 58.0), center + needle * (radius - 8.0), Color.WHITE, 4.0, true)
	_text(PersianText.number(int(round(speed_kmh))), center + Vector2(0.0, 14.0), 48, Color.WHITE)
	_text("کیلومتر بر ساعت", center + Vector2(0.0, 38.0), 15, Color(1, 1, 1, 0.75))
	_text("مرحله %s" % PersianText.number(stage), center + Vector2(0.0, radius - 24.0), 22, color)


func _text(text: String, baseline_center: Vector2, font_size: int, color: Color) -> void:
	var width := 220.0
	draw_string(FONT, baseline_center - Vector2(width * 0.5, 0.0), text,
		HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
