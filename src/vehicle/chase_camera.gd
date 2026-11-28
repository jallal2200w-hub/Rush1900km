class_name ChaseCamera
extends Camera3D
## Third-person camera. It stays locked to the car's position (a lagging camera
## would fall hundreds of metres behind at top speed) and eases only its direction.

var _yaw: float = 0.0
var _shake: float = 0.0


func _ready() -> void:
	near = 0.5
	far = 1700.0


func snap(yaw: float) -> void:
	_yaw = yaw
	_shake = 0.0


func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount, 0.5)


func follow(car_position: Vector3, car_yaw: float, kmh: float, delta: float) -> void:
	_yaw = lerp_angle(_yaw, car_yaw, 1.0 - exp(-7.0 * delta))
	var pace := clampf(kmh / CarModel.MAX_SPEED_KMH, 0.0, 1.0)
	var forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var eye := car_position - forward * (8.0 - 2.2 * pace) + Vector3(0.0, 3.2 - 0.5 * pace, 0.0)
	var stage := SpeedStages.stage_for(kmh)
	var tremble := _shake + (0.025 * (stage - 4) if stage >= 5 else 0.0)
	_shake = move_toward(_shake, 0.0, delta * 1.2)
	eye += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * tremble
	fov = 65.0 + 25.0 * sqrt(pace)
	look_at_from_position(eye, car_position + forward * 8.0)
