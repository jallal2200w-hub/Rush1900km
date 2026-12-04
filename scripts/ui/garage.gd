extends Node3D
## Sports-car showroom: 20 profiles, custom paint and touch/mouse 360 camera.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const CAR_APPEARANCE := preload("res://data/vehicles/player_car.tres")

const PAINTS := [
	{"name":"قرمز آتشین","color":Color(0.62, 0.025, 0.035, 1.0)},
	{"name":"آبی نئون","color":Color(0.015, 0.22, 0.95, 1.0)},
	{"name":"سبز زمردی","color":Color(0.015, 0.48, 0.22, 1.0)},
	{"name":"بنفش خاص","color":Color(0.34, 0.025, 0.58, 1.0)},
	{"name":"مشکی براق","color":Color(0.012, 0.014, 0.02, 1.0)},
	{"name":"سفید صدفی","color":Color(0.88, 0.91, 0.96, 1.0)},
	{"name":"نارنجی مسابقه‌ای","color":Color(1.0, 0.22, 0.015, 1.0)},
	{"name":"طلایی متالیک","color":Color(0.78, 0.48, 0.06, 1.0)}
]

var paint_buttons: Array[Button] = []
var car_buttons: Array[Button] = []
var save_button: Button
var back_button: Button
var selected_color: Color
var selected_vehicle_index := 0
var preview: CarVisual
var camera: Camera3D
var _time := 0.0
var _camera_yaw := 0.7
var _camera_pitch := 0.28
var _camera_mode := "orbit"
var _dragging := false


func _ready() -> void:
	selected_vehicle_index = clampi(Settings.selected_vehicle_index, 0, VehicleCatalog.count() - 1)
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
	add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(4, 4, 2)
	fill.light_energy = 2.0
	fill.omni_range = 14.0
	add_child(fill)

	preview = CarVisual.new()
	add_child(preview)
	_rebuild_preview()

	camera = Camera3D.new()
	camera.fov = 48.0
	camera.far = 250.0
	add_child(camera)
	camera.make_current()


func _rebuild_preview() -> void:
	var appearance := VehicleCatalog.create_appearance(selected_vehicle_index, CAR_APPEARANCE)
	appearance.paint_color = selected_color
	preview.build(appearance)
	preview.position.y = 0.05


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var panel := UiStyle.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.position = Vector2(-450, -330)
	panel.custom_minimum_size = Vector2(420, 660)
	root.add_child(panel)
	var column := UiStyle.column(8)
	panel.add_child(column)
	column.add_child(UiStyle.label("گاراژ ابرخودروها", 34, Color.WHITE, true))
	column.add_child(UiStyle.label("۲۰ ماشین اسپرت • رنگ دلخواه • دوربین ۳۶۰ درجه", 17, UiStyle.WARM))

	var camera_row := HBoxContainer.new()
	camera_row.add_theme_constant_override("separation", 4)
	column.add_child(camera_row)
	_add_camera_button(camera_row, "چرخش", "orbit")
	_add_camera_button(camera_row, "جلو", "front")
	_add_camera_button(camera_row, "عقب", "rear")
	_add_camera_button(camera_row, "کنار", "side")
	_add_camera_button(camera_row, "چرخ جلو", "wheel")

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 440)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := UiStyle.column(7)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	list.add_child(UiStyle.label("انتخاب خودرو", 23, UiStyle.WARM))
	for i in VehicleCatalog.count():
		var button := UiStyle.button("%02d  |  %s" % [i + 1, VehicleCatalog.car_name(i)])
		button.pressed.connect(_select_vehicle.bind(i))
		list.add_child(button)
		car_buttons.append(button)

	list.add_child(UiStyle.label("رنگ بدنه", 23, UiStyle.WARM))
	for i in PAINTS.size():
		var item: Dictionary = PAINTS[i]
		var button := UiStyle.button(str(item.name))
		button.pressed.connect(_select_paint.bind(i))
		list.add_child(button)
		paint_buttons.append(button)

	list.add_child(UiStyle.label("برای چرخاندن دوربین، انگشتت را روی صفحه بکش.", 17, Color(0.72, 0.82, 0.94)))
	save_button = UiStyle.button("ذخیره خودرو و شروع بعدی", true)
	save_button.pressed.connect(_save_and_return)
	column.add_child(save_button)
	back_button = UiStyle.button("بازگشت")
	back_button.pressed.connect(_return_to_menu)
	column.add_child(back_button)


func _add_camera_button(parent: HBoxContainer, label_text: String, mode: String) -> void:
	var button := UiStyle.button(label_text)
	button.custom_minimum_size = Vector2(74, 44)
	button.pressed.connect(_set_camera_mode.bind(mode))
	parent.add_child(button)


func _select_vehicle(index: int) -> void:
	if index < 0 or index >= VehicleCatalog.count():
		return
	selected_vehicle_index = index
	_rebuild_preview()
	print("[CarRush] selected car: ", VehicleCatalog.car_name(index))


func _select_paint(index: int) -> void:
	if index < 0 or index >= PAINTS.size():
		return
	selected_color = PAINTS[index].color
	preview.appearance.paint_color = selected_color
	preview.build(preview.appearance)
	print("[CarRush] selected paint: ", PAINTS[index].name)


func _set_camera_mode(mode: String) -> void:
	_camera_mode = mode
	match mode:
		"front":
			_camera_yaw = PI
			_camera_pitch = 0.20
		"rear":
			_camera_yaw = 0.0
			_camera_pitch = 0.24
		"side":
			_camera_yaw = PI * 0.5
			_camera_pitch = 0.22
		"wheel":
			_camera_yaw = PI
			_camera_pitch = 0.12
	_update_camera()


func _update_camera() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(preview):
		return
	var focus := preview.global_position + Vector3.UP * 0.78
	if _camera_mode == "wheel":
		camera.global_position = preview.to_global(Vector3(1.45, 0.95, -2.05))
		camera.look_at(preview.to_global(Vector3(0.98, 0.42, -1.48)), Vector3.UP)
		return
	var distance := 7.4
	if _camera_mode == "front" or _camera_mode == "rear":
		distance = 6.4
	var horizontal := cos(_camera_pitch) * distance
	var offset := Vector3(sin(_camera_yaw) * horizontal,
		sin(_camera_pitch) * distance + 0.25,
		cos(_camera_yaw) * horizontal)
	camera.global_position = focus + offset
	camera.look_at(focus, Vector3.UP)


func _save_and_return() -> void:
	Settings.selected_vehicle_index = selected_vehicle_index
	Settings.car_paint_color = selected_color
	Settings.save_settings()
	get_tree().change_scene_to_file(MENU_SCENE)


func _return_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _process(delta: float) -> void:
	_time += delta
	if _camera_mode == "orbit" and not _dragging:
		_camera_yaw += delta * 0.22
	_update_camera()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_camera_mode = "orbit"
		_camera_yaw -= event.relative.x * 0.008
		_camera_pitch = clampf(_camera_pitch + event.relative.y * 0.004, 0.08, 0.78)
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_camera_mode = "orbit"
		_camera_yaw -= event.relative.x * 0.008
		_camera_pitch = clampf(_camera_pitch + event.relative.y * 0.004, 0.08, 0.78)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_menu()
