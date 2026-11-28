class_name DriveInput
extends RefCounted
## One tick of driver intent, independent of its source (touch, keyboard, AI, later network).

var throttle: float = 0.0  ## 0..1
var brake: float = 0.0  ## 0..1
var steer: float = 0.0  ## -1 (left) .. +1 (right)


static func make(p_throttle: float = 0.0, p_brake: float = 0.0, p_steer: float = 0.0) -> DriveInput:
	var input := DriveInput.new()
	input.throttle = clampf(p_throttle, 0.0, 1.0)
	input.brake = clampf(p_brake, 0.0, 1.0)
	input.steer = clampf(p_steer, -1.0, 1.0)
	return input


## Strongest value of each control, so touch and keyboard can be used together.
func merged_with(other: DriveInput) -> DriveInput:
	return DriveInput.make(
		maxf(throttle, other.throttle),
		maxf(brake, other.brake),
		steer + other.steer
	)
