class_name Hud
extends Control
## Driving screen overlay. Reads the session state; contains no game rules.

var gauge: SpeedGauge = StageDialGauge.new()
var touch := TouchControls.new()

var _lines := SpeedLines.new()
var _lap_label: Label
var _banner: Label
var _warning: Label
var _stage: int = 1
var _banner_tween: Tween
var _message_time: float = 0.0
var _message: String = ""
var _message_is_hint: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_lines)

	# At the top centre the dial covers only sky, never the car or the road.
	gauge.custom_minimum_size = Vector2(256.0, 256.0)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(gauge, Vector4(0.5, 0.0, 0.5, 0.0), Rect2(-128.0, 8.0, 256.0, 256.0))

	_lap_label = _make_label(26, HORIZONTAL_ALIGNMENT_RIGHT)
	_place(_lap_label, Vector4(1.0, 0.0, 1.0, 0.0), Rect2(-364.0, 20.0, 340.0, 130.0))
	_banner = _make_label(44, HORIZONTAL_ALIGNMENT_CENTER)
	_place(_banner, Vector4(0.5, 0.0, 0.5, 0.0), Rect2(-320.0, 268.0, 640.0, 64.0))
	_banner.pivot_offset = Vector2(320.0, 32.0)
	_banner.modulate.a = 0.0
	_warning = _make_label(28, HORIZONTAL_ALIGNMENT_CENTER)
	_place(_warning, Vector4(0.5, 0.0, 0.5, 0.0), Rect2(-340.0, 336.0, 680.0, 48.0))

	touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(touch)


func refresh(session: DriveSession, delta: float) -> void:
	var kmh := session.car.speed_kmh()
	gauge.set_speed(kmh)
	_lines.set_speed(kmh, delta)
	touch.reverse_selected = session.car.gear == CarModel.Gear.REVERSE

	var stage := SpeedStages.stage_for(kmh)
	if stage > _stage:
		_show_banner("مرحله %s — %s" % [PersianText.number(stage), SpeedStages.NAMES[stage - 1]],
			SpeedStages.color_for(stage))
	_stage = stage

	var laps := session.laps
	var best := PersianText.time(laps.best_lap_time) if laps.best_lap_time > 0.0 else "—"
	_lap_label.text = "دور %s\nزمان: %s\nبهترین: %s" % [
		PersianText.number(laps.laps + 1), PersianText.time(laps.lap_time), best]

	_message_time = maxf(0.0, _message_time - delta)
	if _message_is_hint and kmh > 5.0:
		_message_time = 0.0
	if session.is_wrong_way():
		_set_warning("خلاف جهت مسیر!", Color(1.0, 0.35, 0.3))
	elif session.should_brake_for_turn():
		_set_warning("پیچ نزدیک است — ترمز کنید", Color(1.0, 0.8, 0.2))
	elif _message_time > 0.0:
		_set_warning(_message, Color.WHITE)
	else:
		_set_warning("", Color.WHITE)


func show_message(text: String, seconds: float = 2.5) -> void:
	_message = text
	_message_time = seconds
	_message_is_hint = false


## A message that disappears as soon as the car starts moving.
func show_hint(text: String, seconds: float = 6.0) -> void:
	show_message(text, seconds)
	_message_is_hint = true


func _set_warning(text: String, color: Color) -> void:
	_warning.text = text
	_warning.add_theme_color_override("font_color", color)


func _show_banner(text: String, color: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.modulate.a = 1.0
	_banner.scale = Vector2(1.6, 1.6)
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	_banner_tween.tween_interval(1.0)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)


func _make_label(font_size: int, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _place(node: Control, anchors: Vector4, offsets: Rect2) -> void:
	add_child(node)
	node.anchor_left = anchors.x
	node.anchor_top = anchors.y
	node.anchor_right = anchors.z
	node.anchor_bottom = anchors.w
	node.offset_left = offsets.position.x
	node.offset_top = offsets.position.y
	node.offset_right = offsets.end.x
	node.offset_bottom = offsets.end.y
