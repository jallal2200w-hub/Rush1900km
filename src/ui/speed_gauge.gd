class_name SpeedGauge
extends Control
## Base class for speedometers. New dashboard designs extend this and draw
## themselves from `speed_kmh`; the HUD only calls set_speed().

var speed_kmh: float = 0.0


func set_speed(kmh: float) -> void:
	speed_kmh = maxf(kmh, 0.0)
	queue_redraw()
