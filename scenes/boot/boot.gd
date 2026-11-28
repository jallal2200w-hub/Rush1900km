extends Control
## Entry scene and main menu.

const DRIVE_SCENE := "res://scenes/game/drive.tscn"

var settings: GameSettings
var start_button: Button
var _assist_button: Button


func _ready() -> void:
	if settings == null:
		settings = GameSettings.new()
	var version: String = ProjectSettings.get_setting("application/config/version")
	%VersionLabel.text = "نسخه %s — آفلاین" % PersianText.digits(version)
	var titles: VBoxContainer = $Titles
	if settings.best_lap > 0.0:
		var record := Label.new()
		record.text = "بهترین زمان دور: %s" % PersianText.time(settings.best_lap)
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		record.add_theme_font_size_override("font_size", 24)
		titles.add_child(record)
		titles.move_child(record, %VersionLabel.get_index())
	start_button = MenuButtonFactory.create("شروع رانندگی", _start)
	_assist_button = MenuButtonFactory.create("", _toggle_assist)
	var buttons: Array[Button] = [start_button, _assist_button,
		MenuButtonFactory.create("خروج", get_tree().quit)]
	for i in buttons.size():
		titles.add_child(buttons[i])
		titles.move_child(buttons[i], %VersionLabel.get_index())
	_show_assist()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _start() -> void:
	get_tree().change_scene_to_file(DRIVE_SCENE)


func _toggle_assist() -> void:
	settings.steering_assist = not settings.steering_assist
	settings.save()
	_show_assist()


func _show_assist() -> void:
	_assist_button.text = "کمک فرمان: %s" % ("روشن" if settings.steering_assist else "خاموش")
