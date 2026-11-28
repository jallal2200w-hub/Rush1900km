class_name SpeedStages
extends RefCounted
## The six speed stages of the dashboard. A boundary value belongs to the higher stage.

const LIMITS: Array[float] = [0.0, 165.0, 200.0, 250.0, 300.0, 400.0, 1100.0]  ## km/h
const COLORS: Array[Color] = [
	Color(0.18, 0.85, 0.55), Color(0.2, 0.65, 1.0), Color(1.0, 0.86, 0.2),
	Color(1.0, 0.55, 0.1), Color(1.0, 0.2, 0.2), Color(0.85, 0.3, 1.0),
]
const NAMES: Array[String] = ["شروع", "شتاب", "هیجان", "پرواز", "آتشین", "افسانه‌ای"]
const COUNT := 6


## Stage number from 1 to 6.
static func stage_for(kmh: float) -> int:
	for stage in range(COUNT, 1, -1):
		if kmh >= LIMITS[stage - 1]:
			return stage
	return 1


static func progress_in_stage(kmh: float) -> float:
	var stage := stage_for(kmh)
	return clampf(inverse_lerp(LIMITS[stage - 1], LIMITS[stage], kmh), 0.0, 1.0)


## Needle position from 0 to 1. Every stage gets an equal share of the dial.
static func dial_fraction(kmh: float) -> float:
	return (stage_for(kmh) - 1 + progress_in_stage(kmh)) / float(COUNT)


static func color_for(stage: int) -> Color:
	return COLORS[clampi(stage, 1, COUNT) - 1]
