class_name Hud
extends Control
## Speed, trip distance, map information, the inside view and the hadith captions.

## A caption appears this far before a bridge, plus a few seconds of travel.
const HADITH_NOTICE := 220.0
const HADITH_SECONDS := 7.0

var speedometer: Speedometer
var cockpit: CockpitView
var hadith_panel: PanelContainer
## Distances of the pedestrian bridges along a straight road.
var bridges := PackedFloat32Array()
var _hadith_text: Label
var _hadith_source: Label
var _hadith_left := 0.0
var _hadith_bridge := -1
var _distance: Label
var _credit: Label
var _police_alert: Label
var _info: PanelContainer
var _shown_distance := -1


func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cockpit = CockpitView.new()
	add_child(cockpit)
	speedometer = Speedometer.new()
	add_child(speedometer)
	_info = PanelContainer.new()
	_info.add_theme_stylebox_override("panel", UiStyle.box(Color(0.015, 0.03, 0.07, 0.62), Color(UiStyle.ACCENT, 0.5), 16))
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	_distance = UiStyle.label("", 24, Color.WHITE, true)
	_info.add_child(_distance)
	_credit = UiStyle.label("", 16, Color(1, 1, 1, 0.85))
	_credit.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_credit.add_theme_constant_override("outline_size", 4)
	add_child(_credit)
	_police_alert = UiStyle.label("", 24, Color(1.0, 0.22, 0.18), true)
	_police_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_police_alert.custom_minimum_size = Vector2(620.0, 42.0)
	_police_alert.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_police_alert.add_theme_constant_override("outline_size", 6)
	_police_alert.hide()
	add_child(_police_alert)
	hadith_panel = PanelContainer.new()
	var style := UiStyle.box(Color(0.01, 0.12, 0.11, 0.86), Color(0.85, 0.67, 0.28), 16)
	style.set_content_margin_all(8)
	hadith_panel.add_theme_stylebox_override("panel", style)
	hadith_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := UiStyle.column(0)
	hadith_panel.add_child(column)
	_hadith_text = UiStyle.label("", 22, Color.WHITE, true)
	_hadith_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hadith_text.custom_minimum_size = Vector2(520.0, 0.0)
	column.add_child(_hadith_text)
	_hadith_source = UiStyle.label("", 15, Color(0.95, 0.82, 0.5))
	column.add_child(_hadith_source)
	hadith_panel.hide()
	add_child(hadith_panel)
	resized.connect(layout)
	layout()
	show_distance(0.0)


func layout() -> void:
	var margin := UiStyle.safe_margins(get_viewport())
	_info.position = Vector2(margin.x + 24.0, margin.y + 22.0)
	var x := (size.x - speedometer.size.x) * 0.5
	if cockpit.visible:
		# In the dashboard, between the two thumbs.
		speedometer.position = Vector2(x, size.y - margin.w - speedometer.size.y - 4.0)
		hadith_panel.position = Vector2((size.x - 540.0) * 0.5, margin.y + 22.0)
	else:
		# Top centre keeps the gauge clear of the car and of both thumbs.
		speedometer.position = Vector2(x, margin.y + 2.0)
		hadith_panel.position = Vector2((size.x - 540.0) * 0.5, margin.y + speedometer.size.y + 12.0)
	_credit.position = Vector2(margin.x + 24.0, margin.y + 94.0)
	_police_alert.position = Vector2((size.x - _police_alert.custom_minimum_size.x) * 0.5, margin.y + 112.0)


func set_cockpit(value: bool) -> void:
	cockpit.visible = value
	layout()


func show_credit(text: String) -> void:
	_credit.text = text


func show_police_alert(text: String, visible: bool = true) -> void:
	_police_alert.text = text
	_police_alert.visible = visible


func show_distance(metres: float) -> void:
	var step := int(metres / 10.0)
	if step == _shown_distance:
		return
	_shown_distance = step
	_distance.text = "مسافت: %s کیلومتر" % Persian.digits("%.2f" % (step / 100.0))


func update_from(car: CarController, delta: float) -> void:
	speedometer.reversing = car.speed < -0.2
	speedometer.kmh = car.speed_kmh()
	cockpit.steering = car.steering
	cockpit.braking = car.braking
	show_distance(car.distance_driven)
	_update_hadith(car, delta)


## Shows the hadith of the bridge ahead long enough to read it, even at top speed.
func _update_hadith(car: CarController, delta: float) -> void:
	_hadith_left = maxf(0.0, _hadith_left - delta)
	var s := -car.global_position.z
	var notice := HADITH_NOTICE + maxf(car.speed, 0.0) * 2.0
	for i in bridges.size():
		var ahead := bridges[i] - s
		if ahead > 0.0 and ahead < notice:
			if i != _hadith_bridge:
				_hadith_bridge = i
				var hadith := Hadith.for_bridge(i)
				_hadith_text.text = "%s\n%s" % [hadith.get("ar", ""), hadith.get("fa", "")]
				_hadith_source.text = str(hadith.get("source", ""))
				_hadith_left = HADITH_SECONDS
				hadith_panel.reset_size()
			break
	hadith_panel.visible = _hadith_left > 0.0
