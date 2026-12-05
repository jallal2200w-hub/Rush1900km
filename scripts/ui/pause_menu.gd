class_name PauseMenu
extends Control
## Overlay shown while the game is paused.

signal resume_requested
signal reset_requested
signal menu_requested

var resume_button: Button
var reset_button: Button
var settings_button: Button
var menu_button: Button
var settings_panel: SettingsPanel
var _main: PanelContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.04, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_main = UiStyle.panel()
	center.add_child(_main)
	var column := UiStyle.column()
	_main.add_child(column)
	column.add_child(UiStyle.label("توقف", 44, Color.WHITE, true))
	resume_button = UiStyle.button("ادامه رانندگی", true)
	resume_button.pressed.connect(resume_requested.emit)
	column.add_child(resume_button)
	reset_button = UiStyle.button("برگرداندن خودرو به جاده")
	reset_button.pressed.connect(reset_requested.emit)
	column.add_child(reset_button)
	settings_button = UiStyle.button("تنظیمات")
	settings_button.pressed.connect(_show_settings.bind(true))
	column.add_child(settings_button)
	menu_button = UiStyle.button("منوی اصلی")
	menu_button.pressed.connect(menu_requested.emit)
	column.add_child(menu_button)
	settings_panel = SettingsPanel.new()
	settings_panel.closed.connect(_show_settings.bind(false))
	center.add_child(settings_panel)
	_show_settings(false)


func open() -> void:
	_show_settings(false)
	show()


## Handles "back": leaves settings first. Returns true if it consumed the request.
func go_back() -> bool:
	if settings_panel.visible:
		settings_panel.close()
		return true
	return false


func _show_settings(value: bool) -> void:
	settings_panel.visible = value
	_main.visible = not value
