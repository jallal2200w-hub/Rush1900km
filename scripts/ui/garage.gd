extends Node3D
## Simple 3D showroom for selecting and saving the player's paint colour.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const CAR_APPEARANCE := preload("res://data/vehicles/player_car.tres")

const PAINTS := [
	{"name": "آبی مسابقه‌ای", "color": Color(0.018, 0.12, 0.32, 1.0)},
	{"name": "قرمز اسپرت", "color": Color(0.62, 0.025, 0.035, 1.0)},
	{"name": "مشکی براق", "color": Color(0.018, 0.022, 0.03, 1.0)},
	{"name": "سفید صدفی", "color": Color(0.82, 0.86, 0.9, 1.0)}
]

var paint_buttons: Array[Button] = []
var save_button: Button
var back_button: Button
var selected_color: Color
var preview: CarVisual
var camera: Camera3D
var _time := 0.0


func _ready() -> void:
	selected_color = Settings.car_paint_color
	_build_showroom()
	_build_ui()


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
	var appearance: CarAppearance = CAR_APPEARANCE.duplicate(true)
	appearance.paint_color = selected_color
	preview.build(appearance)
	preview.position.y = 0.05

	camera = Camera3D.new()
	camera.position = Vector3(5.5, 3.2, -7.5)
	camera.fov = 48.0
	add_child(camera)
	camera.look_at(Vector3(0, 0.8, 0))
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
	column.add_child(UiStyle.label("رنگ بدنه را انتخاب کن", 25, UiStyle.WARM))
	for i in PAINTS.size():
		var item: Dictionary = PAINTS[i]
		var button := UiStyle.button(str(item.name))
		button.pressed.connect(_select_paint.bind(i))
		column.add_child(button)
		paint_buttons.append(button)
	column.add_child(UiStyle.label("انتخابت را ذخیره کن تا در رانندگی هم بماند.", 18, Color(0.72, 0.82, 0.94)))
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


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(preview):
		preview.rotation.y = sin(_time * 0.22) * 0.12


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_menu()
