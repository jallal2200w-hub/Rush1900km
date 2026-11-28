class_name MenuButtonFactory
extends RefCounted
## Large, finger-friendly menu buttons shared by the main and pause menus.


static func create(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.text_direction = Control.TEXT_DIRECTION_RTL
	button.custom_minimum_size = Vector2(420.0, 72.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	return button
