class_name SettingsPanel
extends PanelContainer
## Settings editor; every control writes straight to the Settings autoload.

signal closed

var quality_button: Button
var steering_slider: HSlider
var camera_slider: HSlider
var sound_button: Button


func _ready() -> void:
	var style := UiStyle.box(UiStyle.PANEL, Color(UiStyle.ACCENT, 0.55), 28)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)
	var column := UiStyle.column(6)
	add_child(column)
	column.add_child(UiStyle.label("تنظیمات", 32, Color.WHITE, true))
	quality_button = UiStyle.button("")
	quality_button.pressed.connect(_toggle_quality)
	column.add_child(quality_button)
	sound_button = UiStyle.button("")
	sound_button.pressed.connect(_toggle_sound)
	column.add_child(sound_button)
	column.add_child(UiStyle.label("حساسیت فرمان", 24))
	steering_slider = _slider(0.6, 1.4, Settings.steering_sensitivity)
	steering_slider.value_changed.connect(func(value: float) -> void: Settings.steering_sensitivity = value)
	column.add_child(steering_slider)
	column.add_child(UiStyle.label("فاصله دوربین", 24))
	camera_slider = _slider(0.8, 1.4, Settings.camera_distance)
	camera_slider.value_changed.connect(func(value: float) -> void: Settings.camera_distance = value)
	column.add_child(camera_slider)
	var back := UiStyle.button("ذخیره و بازگشت", true)
	back.pressed.connect(close)
	column.add_child(back)
	_update_quality_text()
	_update_sound_text()


func close() -> void:
	Settings.save_settings()
	closed.emit()


func _toggle_quality() -> void:
	Settings.quality = Settings.Quality.LOW if Settings.quality == Settings.Quality.HIGH else Settings.Quality.HIGH
	_update_quality_text()
	Settings.changed.emit()


func _update_quality_text() -> void:
	quality_button.text = "کیفیت گرافیک: %s" % ("بالا" if Settings.quality == Settings.Quality.HIGH else "روان")


func _toggle_sound() -> void:
	Settings.sound_on = not Settings.sound_on
	_update_sound_text()
	Settings.changed.emit()


func _update_sound_text() -> void:
	sound_button.text = "صدا: %s" % ("روشن" if Settings.sound_on else "خاموش")


func _slider(minimum: float, maximum: float, value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 0.05
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(380, 44)
	var track := UiStyle.box(Color(1, 1, 1, 0.18), Color.TRANSPARENT, 8, 0)
	track.set_content_margin_all(6)
	var filled := UiStyle.box(UiStyle.ACCENT, Color.TRANSPARENT, 8, 0)
	filled.set_content_margin_all(6)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	var knob := GradientTexture2D.new()
	knob.width = 40
	knob.height = 40
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.85, 0.95])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	knob.gradient = gradient
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob)
	return slider
