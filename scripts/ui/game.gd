extends Node
## Driving session: world, car, camera, HUD, touch controls and pause menu.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const CAR_SCENE := preload("res://scenes/car.tscn")

var world: World
var car: CarController
var camera: ChaseCamera
var hud: Hud
var controls: TouchControls
var pause_menu: PauseMenu
var audio: CarAudio
var helicopter: PoliceHelicopter
var jet: JetPursuit
var pedestrian: PedestrianController
var milad_tower: MiladTower
var milad_entry_button: Button
var elevator_board_button: Button
var elevator_lobby_button: Button
var elevator_restaurant_button: Button
var elevator_deck_button: Button
var inside_milad_lobby := false
var in_elevator := false
var tower_floor := "outside"
var _elevator_origin_floor := "lobby"
var _parked_car_transform: Transform3D
var skid_marks: SkidMarks
var _moved := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var level := Node3D.new()
	level.name = "Level"
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	world = World.new()
	world.name = "World"
	level.add_child(world)
	milad_tower = world.get_node_or_null("City/MiladTower") as MiladTower
	car = CAR_SCENE.instantiate()
	car.appearance = car.appearance.duplicate(true)
	car.appearance.paint_color = Settings.car_paint_color
	level.add_child(car)
	car.teleport(world.spawn_transform())
	camera = ChaseCamera.new()
	level.add_child(camera)
	camera.follow(car)
	camera.make_current()
	skid_marks = SkidMarks.new()
	skid_marks.car = car
	level.add_child(skid_marks)
	audio = CarAudio.new()
	level.add_child(audio)
	helicopter = PoliceHelicopter.new()
	helicopter.name = "PoliceHelicopterController"
	helicopter.car = car
	level.add_child(helicopter)
	jet = JetPursuit.new()
	jet.name = "JetPursuitController"
	jet.car = car
	level.add_child(jet)
	if world.city or world.speedway:
		car.straight_length = world.city.length if world.city else world.roads[0].length()
		car.wrapped.connect(func() -> void:
			skid_marks.clear()
			camera.snap())

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	layer.add_child(hud)
	hud.show_credit(world.provider.attribution if world.provider else "")
	if not world.load_error.is_empty():
		hud.show_credit("خطا در بارگذاری نقشه: %s" % world.load_error)
	controls = TouchControls.new()
	controls.process_mode = Node.PROCESS_MODE_PAUSABLE
	layer.add_child(controls)
	milad_entry_button = Button.new()
	milad_entry_button.name = "MiladEntryButton"
	milad_entry_button.text = "ورود به لابی برج"
	milad_entry_button.size = Vector2(230.0, 58.0)
	milad_entry_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	milad_entry_button.position = Vector2(-115.0, -138.0)
	milad_entry_button.visible = false
	milad_entry_button.process_mode = Node.PROCESS_MODE_PAUSABLE
	layer.add_child(milad_entry_button)
	milad_entry_button.pressed.connect(_use_milad_entrance)
	elevator_board_button = _make_tower_button(layer, "ElevatorBoardButton", "سوار آسانسور", -205.0, _board_elevator)
	elevator_lobby_button = _make_tower_button(layer, "ElevatorLobbyButton", "طبقه لابی", -265.0, _travel_to_lobby)
	elevator_restaurant_button = _make_tower_button(layer, "ElevatorRestaurantButton", "رفتن به رستوران", -325.0, _travel_to_restaurant)
	elevator_deck_button = _make_tower_button(layer, "ElevatorDeckButton", "رفتن به سکوی تماشا", -385.0, _travel_to_observation_deck)
	pause_menu = PauseMenu.new()
	layer.add_child(pause_menu)
	pause_menu.hide()
	if world.city:
		hud.bridges = world.city.bridges

	controls.pause_requested.connect(set_paused.bind(true))
	controls.reset_requested.connect(reset_car)
	controls.view_requested.connect(toggle_view)
	controls.walk_toggle_requested.connect(_toggle_walk_mode)
	controls.jump_requested.connect(_jump_from_tower)
	controls.parachute_requested.connect(_deploy_parachute)
	pause_menu.resume_requested.connect(set_paused.bind(false))
	pause_menu.reset_requested.connect(func() -> void:
		reset_car()
		set_paused(false))
	pause_menu.menu_requested.connect(go_to_menu)
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	_report_layout()


func _report_layout() -> void:
	await get_tree().create_timer(2.0).timeout
	controls.layout()
	hud.layout()
	UiStyle.log_position("gas", controls.gas)
	print("[CarRush] game ready")


func _exit_tree() -> void:
	if Settings.changed.is_connected(_apply_settings):
		Settings.changed.disconnect(_apply_settings)


func set_paused(value: bool) -> void:
	controls.release_all()
	controls.visible = not value
	get_tree().paused = value
	print("[CarRush] paused" if value else "[CarRush] resumed")
	if value:
		pause_menu.open()
	else:
		pause_menu.hide()


func reset_car() -> void:
	car.teleport(world.recovery_transform(car.global_transform))
	skid_marks.lift()
	camera.snap()


## Switches between the driver's seat and the camera behind the car.
func toggle_view() -> void:
	if pedestrian != null:
		pedestrian.cycle_camera()
		return
	camera.cycle_view()
	Settings.cockpit_view = camera.view_mode == ChaseCamera.ViewMode.DRIVER_EYES
	Settings.save_settings()


func go_to_menu() -> void:
	controls.release_all()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)



## Switches between driving and first-person walking beside the car.
func _toggle_walk_mode() -> void:
	if pedestrian == null:
		if car.speed_kmh() > 3.0:
			hud.show_credit("برای پیاده‌شدن، اول ماشین را متوقف کن.")
			return
		controls.release_all()
		_parked_car_transform = car.global_transform
		car.player_controlled = false
		car.hide()
		pedestrian = PedestrianController.new()
		world.add_child(pedestrian)
		pedestrian.global_position = car.global_position + car.global_transform.basis.x * 2.0
		pedestrian.rotation.y = car.rotation.y
		controls.set_walk_mode(true)
		pedestrian.view_camera.make_current()
	else:
		if in_elevator:
			hud.show_credit("اول سفر آسانسور را تمام کن.")
			return
		controls.release_all()
		car.teleport(_parked_car_transform)
		car.show()
		car.player_controlled = true
		pedestrian.queue_free()
		pedestrian = null
		inside_milad_lobby = false
		tower_floor = "outside"
		milad_entry_button.visible = false
		controls.set_walk_mode(false)
		camera.follow(car)
		camera.make_current()
		camera.snap()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	hud.update_from(car, delta)
	audio.update(car, delta)
	if not _moved and car.speed_kmh() > 20.0:
		_moved = true
		print("[CarRush] car is moving")
	if car.global_position.y < -5.0:
		reset_car()
	_update_milad_entry_button()


func _jump_from_tower() -> void:
	if pedestrian == null or tower_floor != "observation" or in_elevator:
		hud.show_credit("برای پرش، اول به سکوی تماشای برج برو.")
		return
	if pedestrian.jump_from_tower():
		hud.show_credit("پریدی! حالا در زمان مناسب چتر را باز کن.")


func _deploy_parachute() -> void:
	if pedestrian != null and pedestrian.deploy_parachute():
		hud.show_credit("چتر نجات باز شد؛ حرکتت را کنترل کن.")


func _make_tower_button(parent: Node, node_name: String, caption: String, bottom_offset: float, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.size = Vector2(230.0, 52.0)
	button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	button.position = Vector2(-115.0, bottom_offset)
	button.visible = false
	button.process_mode = Node.PROCESS_MODE_PAUSABLE
	parent.add_child(button)
	button.pressed.connect(action)
	return button


func _tower_floor_height(floor_name: String) -> float:
	match floor_name:
		"restaurant":
			return 292.5
		"observation":
			return 301.0
		_:
			return 1.8


func _board_elevator() -> void:
	if pedestrian == null or milad_tower == null or in_elevator:
		return
	if tower_floor == "outside":
		return
	var target := milad_tower.to_global(Vector3(2.2, _tower_floor_height(tower_floor) + 0.02, 0.0))
	if pedestrian.global_position.distance_to(target) > 9.0:
		return
	controls.release_all()
	_elevator_origin_floor = tower_floor
	in_elevator = true
	pedestrian.reparent(milad_tower.interior.elevator_cabin, true)
	pedestrian.position = Vector3(0.0, 0.02, 0.0)
	pedestrian.rotation = Vector3.ZERO
	pedestrian.set_physics_process(false)
	milad_tower.interior.open_elevator_doors()
	hud.show_credit("سوار آسانسور شدی؛ مقصد را انتخاب کن.")


func _finish_elevator_trip(destination: String, target_y: float) -> void:
	if not in_elevator or pedestrian == null:
		return
	elevator_lobby_button.disabled = true
	elevator_restaurant_button.disabled = true
	elevator_deck_button.disabled = true
	await milad_tower.interior.ride_elevator(target_y)
	pedestrian.reparent(world, true)
	pedestrian.set_physics_process(true)
	pedestrian.global_position = milad_tower.to_global(Vector3(2.2, target_y + 0.02, 0.0))
	pedestrian.rotation.y = -PI * 0.5
	tower_floor = destination
	in_elevator = false
	elevator_lobby_button.disabled = false
	elevator_restaurant_button.disabled = false
	elevator_deck_button.disabled = false
	hud.show_credit("به %s رسیدی." % _tower_floor_label(destination))


func _tower_floor_label(floor_name: String) -> String:
	match floor_name:
		"restaurant":
			return "رستوران برج میلاد"
		"observation":
			return "سکوی تماشای برج میلاد"
		_:
			return "لابی برج میلاد"


func _travel_to_lobby() -> void:
	if _elevator_origin_floor != "lobby":
		await _finish_elevator_trip("lobby", _tower_floor_height("lobby"))


func _travel_to_restaurant() -> void:
	if _elevator_origin_floor != "restaurant":
		await _finish_elevator_trip("restaurant", _tower_floor_height("restaurant"))


func _travel_to_observation_deck() -> void:
	if _elevator_origin_floor != "observation":
		await _finish_elevator_trip("observation", _tower_floor_height("observation"))


func _update_milad_entry_button() -> void:
	if pedestrian == null or milad_tower == null:
		milad_entry_button.visible = false
		elevator_board_button.visible = false
		elevator_lobby_button.visible = false
		elevator_restaurant_button.visible = false
		elevator_deck_button.visible = false
		return
	var entrance_target := milad_tower.to_global(Vector3(-20.0 if inside_milad_lobby else -30.0, 0.65, 0.0))
	milad_entry_button.visible = (tower_floor == "lobby" or tower_floor == "outside") and pedestrian.global_position.distance_to(entrance_target) <= 8.0
	milad_entry_button.text = "خروج از لابی" if inside_milad_lobby else "ورود به لابی برج"
	var lift_target := milad_tower.to_global(Vector3(2.2, _tower_floor_height(tower_floor) + 0.02, 0.0))
	var near_lift := pedestrian.global_position.distance_to(lift_target) <= 9.0
	elevator_board_button.visible = not in_elevator and tower_floor != "outside" and near_lift
	elevator_lobby_button.visible = in_elevator and _elevator_origin_floor != "lobby"
	elevator_restaurant_button.visible = in_elevator and _elevator_origin_floor != "restaurant"
	elevator_deck_button.visible = in_elevator and _elevator_origin_floor != "observation"


func _use_milad_entrance() -> void:
	if pedestrian == null or milad_tower == null:
		return
	if inside_milad_lobby:
		milad_tower.interior.close_entrance()
		pedestrian.global_position = milad_tower.to_global(Vector3(-36.0, 0.25, 0.0))
		pedestrian.rotation.y = -PI * 0.5
		inside_milad_lobby = false
		tower_floor = "outside"
		hud.show_credit("از لابی برج خارج شدی.")
	else:
		milad_tower.interior.open_entrance()
		pedestrian.global_position = milad_tower.to_global(Vector3(-20.0, 1.62, 0.0))
		pedestrian.rotation.y = PI * 0.5
		inside_milad_lobby = true
		tower_floor = "lobby"
		hud.show_credit("به لابی برج میلاد خوش آمدی!")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_back()
	elif event.is_action_pressed("reset_car") and not get_tree().paused:
		reset_car()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C:
		toggle_view()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		_toggle_walk_mode()
	elif event is InputEventScreenDrag and pedestrian != null:
		pedestrian.look_by(event.relative)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not get_tree().paused:
			set_paused(true)


func _back() -> void:
	if not get_tree().paused:
		set_paused(true)
	elif not pause_menu.go_back():
		set_paused(false)


func _apply_settings() -> void:
	Settings.apply_graphics(get_viewport(), world.sun)
	if camera.view_mode != ChaseCamera.ViewMode.HOOD:
		camera.cockpit = Settings.cockpit_view
	hud.set_cockpit(camera.view_mode == ChaseCamera.ViewMode.DRIVER_EYES)
	camera.snap()
