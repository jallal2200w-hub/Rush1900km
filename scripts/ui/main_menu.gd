extends Node
## Start menu with the player's car shown on the road behind it.

const GAME_SCENE := "res://scenes/game.tscn"
const GARAGE_SCENE := "res://scenes/garage.tscn"
const CAR_SCENE := preload("res://scenes/car.tscn")

var world: World
var car: CarController
var camera: Camera3D
var start_button: Button
var speedway_button: Button
var garage_button: Button
var settings_button: Button
var quit_button: Button
var settings_panel: SettingsPanel
var _main_panel: PanelContainer
var _holder: MarginContainer
var _loading: Label
var _time := 0.0
var _starting := false


func _ready() -> void:
	get_tree().paused = false
	world = World.new()
	add_child(world)
	car = CAR_SCENE.instantiate()
	car.player_controlled = false
	car.appearance = car.appearance.duplicate(true)
	car.appearance.paint_color = Settings.car_paint_color
	add_child(car)
	car.teleport(world.spawn_transform())
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.far = 22000.0
	add_child(camera)
	camera.make_current()
	_build_ui()
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	_orbit(0.0)
	_report_layout()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_apply_settings):
		Settings.changed.disconnect(_apply_settings)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var screen := Control.new()
	screen.layout_direction = Control.LAYOUT_DIRECTION_LTR
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	_holder = MarginContainer.new()
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(_holder)
	screen.resized.connect(_apply_margins)
	_apply_margins()

	_main_panel = UiStyle.panel()
	_main_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_main_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_holder.add_child(_main_panel)
	var column := UiStyle.column()
	_main_panel.add_child(column)
	column.add_child(UiStyle.label("CAR RUSH", 58, Color.WHITE, true))
	column.add_child(UiStyle.label("۱۹۰۰ کیلومتر", 44, UiStyle.WARM, true))
	column.add_child(UiStyle.label("مسیر رانندگی را انتخاب کن", 24, Color(0.68, 0.84, 1.0)))
	start_button = UiStyle.button("تهران پرترافیک", true)
	start_button.pressed.connect(start_game.bind("res://data/maps/active_map.json"))
	column.add_child(start_button)
	column.add_child(UiStyle.label("خودروهای دیگر • سبقت • برج میلاد", 18, Color(0.68, 0.84, 1.0)))
	speedway_button = UiStyle.button("آزادراه سرعت ۱۹۰۰")
	speedway_button.pressed.connect(start_game.bind("res://data/maps/speedway.json"))
	column.add_child(speedway_button)
	column.add_child(UiStyle.label("جاده خلوت • بدون ترافیک • تعقیب جت و هلی‌کوپتر", 18, Color(1.0, 0.72, 0.38)))
	garage_button = UiStyle.button("گاراژ و انتخاب رنگ")
	garage_button.pressed.connect(open_garage)
	column.add_child(garage_button)
	settings_button = UiStyle.button("تنظیمات")
	settings_button.pressed.connect(_show_settings.bind(true))
	column.add_child(settings_button)
	quit_button = UiStyle.button("خروج")
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	column.add_child(quit_button)

	settings_panel = SettingsPanel.new()
	settings_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	settings_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	settings_panel.closed.connect(_show_settings.bind(false))
	_holder.add_child(settings_panel)

	_loading = UiStyle.label("در حال آماده‌سازی جاده…", 40, Color.WHITE, true)
	_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := UiStyle.box(Color(0.02, 0.03, 0.07, 0.85), Color.TRANSPARENT, 0, 0)
	_loading.add_theme_stylebox_override("normal", shade)
	_loading.hide()
	screen.add_child(_loading)
	_show_settings(false)


func _apply_margins() -> void:
	var margin := UiStyle.safe_margins(get_viewport())
	_holder.add_theme_constant_override("margin_left", int(margin.x) + 40)
	_holder.add_theme_constant_override("margin_top", int(margin.y) + 24)
	_holder.add_theme_constant_override("margin_right", int(margin.z) + 56)
	_holder.add_theme_constant_override("margin_bottom", int(margin.w) + 24)


## Waits for the window to settle, then reports the layout.
func _report_layout() -> void:
	await get_tree().create_timer(3.0).timeout
	_apply_margins()
	await get_tree().process_frame
	await get_tree().process_frame
	UiStyle.log_position("start", start_button)
	print("[CarRush] main menu ready")


func start_game(map_config_path: String = "") -> void:
	if _starting:
		return
	_starting = true
	if not map_config_path.is_empty():
		Settings.selected_map_config = map_config_path
		Settings.save_settings()
	_loading.show()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(GAME_SCENE)


func open_garage() -> void:
	get_tree().change_scene_to_file(GARAGE_SCENE)


func _show_settings(value: bool) -> void:
	settings_panel.visible = value
	_main_panel.visible = not value


func _process(delta: float) -> void:
	_time += delta
	_orbit(_time)


## Slow sway around the rear three-quarter view; the car sits left of the panel.
func _orbit(time: float) -> void:
	var forward := -car.global_transform.basis.z
	var angle := deg_to_rad(-38.0 + sin(time * 0.18) * 16.0)
	var offset := (-forward).rotated(Vector3.UP, angle) * 8.6 + Vector3.UP * 2.3
	camera.global_position = car.global_position + offset
	camera.look_at(car.global_position + Vector3.UP * 0.8)
	camera.rotate_object_local(Vector3.UP, deg_to_rad(-14.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if settings_panel.visible:
			settings_panel.close()
		else:
			get_tree().quit()


func _apply_settings() -> void:
	Settings.apply_graphics(get_viewport(), world.sun)
