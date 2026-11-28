class_name GameSettings
extends RefCounted
## Player settings and records, stored only on the device.

const DEFAULT_PATH := "user://settings.cfg"

var path: String
var steering_assist: bool = true
var best_lap: float = 0.0


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	steering_assist = bool(file.get_value("driving", "steering_assist", true))
	best_lap = float(file.get_value("records", "best_lap", 0.0))


func save() -> Error:
	var file := ConfigFile.new()
	file.set_value("driving", "steering_assist", steering_assist)
	file.set_value("records", "best_lap", best_lap)
	return file.save(path)
