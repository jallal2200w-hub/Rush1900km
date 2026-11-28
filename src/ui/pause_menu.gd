class_name PauseMenu
extends ColorRect

signal resume_requested
signal restart_requested
signal assist_toggled
signal menu_requested

var _assist_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.0, 0.02, 0.05, 0.72)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	add_child(box)
	var title := Label.new()
	title.text = "توقف بازی"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	box.add_child(title)
	box.add_child(MenuButtonFactory.create("ادامه", resume_requested.emit))
	_assist_button = MenuButtonFactory.create("", assist_toggled.emit)
	box.add_child(_assist_button)
	box.add_child(MenuButtonFactory.create("شروع دوباره از خط آغاز", restart_requested.emit))
	box.add_child(MenuButtonFactory.create("منوی اصلی", menu_requested.emit))
	hide()


func set_assist(enabled: bool) -> void:
	_assist_button.text = "کمک فرمان: %s" % ("روشن" if enabled else "خاموش")
