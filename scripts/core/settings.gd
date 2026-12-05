extends Node
## Autoload "Settings": player preferences, persisted to user://settings.cfg.

signal changed

const SAVE_PATH := "user://settings.cfg"

enum Quality { LOW, HIGH }

var quality: Quality = Quality.HIGH
## Multiplier for how fast the steering wheel reacts (0.6 .. 1.4).
var steering_sensitivity: float = 1.0
## Multiplier for chase camera distance (0.8 .. 1.4).
var camera_distance: float = 1.0
## True: view from inside the car. False: camera behind the car.
var cockpit_view: bool = true
var sound_on: bool = true
## Paint selected in the garage.
var car_paint_color: Color = Color(0.008, 0.01, 0.016, 1.0)
## Map selected on the start screen.
var selected_map_config: String = "res://data/maps/active_map.json"

var save_path: String = SAVE_PATH


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	quality = clampi(int(config.get_value("graphics", "quality", quality)), 0, 1) as Quality
	steering_sensitivity = clampf(float(config.get_value("controls", "steering_sensitivity", steering_sensitivity)), 0.6, 1.4)
	camera_distance = clampf(float(config.get_value("camera", "distance", camera_distance)), 0.8, 1.4)
	cockpit_view = bool(config.get_value("camera", "cockpit", cockpit_view))
	sound_on = bool(config.get_value("audio", "sound", sound_on))
	car_paint_color = config.get_value("vehicle", "paint_color", car_paint_color)
	selected_map_config = str(config.get_value("map", "selected_map_config", selected_map_config))
	if not FileAccess.file_exists(selected_map_config):
		selected_map_config = "res://data/maps/active_map.json"


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", int(quality))
	config.set_value("controls", "steering_sensitivity", steering_sensitivity)
	config.set_value("camera", "distance", camera_distance)
	config.set_value("camera", "cockpit", cockpit_view)
	config.set_value("audio", "sound", sound_on)
	config.set_value("vehicle", "paint_color", car_paint_color)
	config.set_value("map", "selected_map_config", selected_map_config)
	var error := config.save(save_path)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))
	changed.emit()


## Applies graphics quality to a viewport and the sun of the loaded scene.
func apply_graphics(viewport: Viewport, sun: DirectionalLight3D) -> void:
	var high := quality == Quality.HIGH
	viewport.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	viewport.scaling_3d_scale = 1.0 if high else 0.75
	if sun:
		sun.shadow_enabled = high
