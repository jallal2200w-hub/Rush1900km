class_name Hud
extends Control
## Speed, trip distance and map information.

var speedometer: Speedometer
var _distance: Label
var _credit: Label
var _info: PanelContainer
var _shown_distance := -1


func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	speedometer = Speedometer.new()
	add_child(speedometer)
	_info = PanelContainer.new()
	_info.add_theme_stylebox_override("panel", UiStyle.box(Color(0.015, 0.03, 0.07, 0.62), Color(UiStyle.ACCENT, 0.5), 16))
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	_distance = UiStyle.label("", 26, Color.WHITE, true)
	_info.add_child(_distance)
	_credit = UiStyle.label("", 16, Color(1, 1, 1, 0.8))
	add_child(_credit)
	resized.connect(layout)
	layout()
	show_distance(0.0)


func layout() -> void:
	var margin := UiStyle.safe_margins(get_viewport())
	_info.position = Vector2(margin.x + 24.0, margin.y + 22.0)
	# Top centre keeps the gauge clear of the car and of both thumbs.
	speedometer.position = Vector2((size.x - speedometer.size.x) * 0.5, margin.y + 2.0)
	_credit.position = Vector2(margin.x + 24.0, margin.y + 100.0)


func show_credit(text: String) -> void:
	_credit.text = text


func show_distance(metres: float) -> void:
	var step := int(metres / 10.0)
	if step == _shown_distance:
		return
	_shown_distance = step
	_distance.text = "مسافت طی‌شده: %s کیلومتر" % Persian.digits("%.2f" % (step / 100.0))


func update_from(car: CarController) -> void:
	speedometer.reversing = car.speed < -0.2
	speedometer.kmh = car.speed_kmh()
	show_distance(car.distance_driven)
