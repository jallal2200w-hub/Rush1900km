extends Node3D
## 3D showroom with touch/mouse orbit controls and paint selection.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const CAR_APPEARANCE := preload("res://data/vehicles/player_car.tres")

const PAINTS := [
	{"name": "مشکی براق", "color": Color(0.008, 0.01, 0.016, 1.0)},
	{"name": "آبی مسابقه‌ای", "color": Color(0.018, 0.12, 0.32, 1.0)},
	{"name": "قرمز اسپرت", "color": Color(0.62, 0.025, 0.035, 1.0)},
	{"name": "سفید صدفی", "color": Color(0.82, 0.86, 0.9, 1.0)}
]

var paint_buttons: Array[Button] = []
var save_button: Button
var back_button: Button
var selected_color: Color
var preview: CarVisual
var camera: Camera3D
var _orbit_yaw := deg_to_rad(38.0)
var _orbit_pitch := deg_to_rad(18.0)
var _camera_distance := 8.5
var _dragging_mouse := false
var _active_touch := -1


func _ready() -> void:
	selected_color = Settings.car_paint_color
	_build_showroom()
	_build_ui()
	_update_camera()


func _build_showroom() -> void:
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(32, 32)
	floor.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.035, 0.05, 0.08)
	floor_material.metallic = 0.25
	floor_material.roughness = 0.38
	floor.material_override = floor_material
	add_child(floor)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -32, 0)
	light.light_energy = 1.7
	light.shadow_enabled = true
	add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(4, 4, 2)
	fill.light_energy = 2.0
	fill.omni_range = 14.0
	add_child(fill)
	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-4, 2.8, -3)
	rim_light.light_color = Color(0.45, 0.62, 1.0)
	rim_light.light_energy = 1.6
	rim_light.omni_range = 12.0
	add_child(rim_light)

	preview = CarVisual.new()
	add_child(preview)
	var appearance: CarAppearance = CAR_APPEARANCE.duplicate(true)
	appearance.paint_color = selected_color
	appearance.paint_metallic = 0.92
	appearance.paint_roughness = 0.12
	preview.build(appearance)
	preview.position.y = 0.05

	camera = Camera3D.new()
	camera.fov = 48.0
	camera.near = 0.05
	add_child(camera)
	camera.current = true


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var panel := UiStyle.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.position = Vector2(-450, -300)
	panel.custom_minimum_size = Vector2(420, 600)
	root.add_child(panel)
	var column := UiStyle.column(14)
	panel.add_child(column)
	column.add_child(UiStyle.label("گاراژ خودرو", 42, Color.WHITE, true))
	column.add_child(UiStyle.label("برای چرخاندن خودرو، صفحه را بکش", 20, UiStyle.WARM))
	column.add_child(UiStyle.label("زوم: چرخ ماوس", 16, Color(0.72, 0.82, 0.94)))
	for i in PAINTS.size():
		var item: Dictionary = PAINTS[i]
		var button := UiStyle.button(str(item.name))
		button.pressed.connect(_select_paint.bind(i))
		column.add_child(button)
		paint_buttons.append(button)
	column.add_child(UiStyle.label("رنگ بدنه در رانندگی هم ذخیره می‌شود.", 18, Color(0.72, 0.82, 0.94)))
	save_button = UiStyle.button("ذخیره خودرو", true)
	save_button.pressed.connect(_save_and_return)
	column.add_child(save_button)
	back_button = UiStyle.button("بازگشت")
	back_button.pressed.connect(_return_to_menu)
	column.add_child(back_button)


func _select_paint(index: int) -> void:
	if index < 0 or index >= PAINTS.size():
		return
	selected_color = PAINTS[index].color
	preview.appearance.paint_color = selected_color
	preview.build(preview.appearance)
	print("[CarRush] garage paint selected: ", PAINTS[index].name)


func _save_and_return() -> void:
	Settings.car_paint_color = selected_color
	Settings.save_settings()
	get_tree().change_scene_to_file(MENU_SCENE)


func _return_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _active_touch == -1:
			_active_touch = event.index
		elif not event.pressed and event.index == _active_touch:
			_active_touch = -1
	elif event is InputEventScreenDrag and event.index == _active_touch:
		_orbit_yaw -= event.relative.x * 0.008
		_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.006, deg_to_rad(5.0), deg_to_rad(72.0))
		_update_camera()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging_mouse = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera_distance = maxf(5.0, _camera_distance - 0.55)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera_distance = minf(13.0, _camera_distance + 0.55)
			_update_camera()
	elif event is InputEventMouseMotion and _dragging_mouse:
		_orbit_yaw -= event.relative.x * 0.008
		_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.006, deg_to_rad(5.0), deg_to_rad(72.0))
		_update_camera()


func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	var focus := Vector3(0.0, 0.82, 0.0)
	var horizontal := _camera_distance * cos(_orbit_pitch)
	camera.position = focus + Vector3(
		sin(_orbit_yaw) * horizontal,
		sin(_orbit_pitch) * _camera_distance,
		cos(_orbit_yaw) * horizontal
	)
	camera.look_at(focus, Vector3.UP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_menu()
