extends Node3D
## Connects the offline driving session to the 3D world, camera, HUD and menus.

const MENU_SCENE := "res://scenes/boot/boot.tscn"
const RENDER_HEIGHT := 720.0  ## 3D is rendered at most at this height

var settings: GameSettings
var session: DriveSession
var hud := Hud.new()
var pause_menu := PauseMenu.new()
## When set, replaces touch and keyboard input (automated tests, replays).
var input_override: DriveInput = null

var _car := CarVisual.new()
var _camera := ChaseCamera.new()
var _obstacle_view := ObstacleView.new()


func _ready() -> void:
	if settings == null:
		settings = GameSettings.new()
	_build_environment()
	_new_session()
	var world := TrackBuilder.new()
	add_child(world)
	world.build(session.track)
	add_child(_obstacle_view)
	_obstacle_view.build(session.track, session.obstacles)
	add_child(_car)
	add_child(_camera)
	_camera.current = true

	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(pause_menu)
	hud.touch.gear_pressed.connect(_change_gear)
	hud.touch.pause_pressed.connect(set_paused.bind(true))
	pause_menu.resume_requested.connect(set_paused.bind(false))
	pause_menu.restart_requested.connect(restart)
	pause_menu.assist_toggled.connect(_toggle_assist)
	pause_menu.menu_requested.connect(_open_menu)
	pause_menu.set_assist(settings.steering_assist)

	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	_place_car(0.0)
	_snap_view()
	hud.show_hint("برای حرکت، دکمه گاز را نگه دارید")


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	var input := input_override if input_override != null else hud.touch.current_input().merged_with(_keyboard())
	session.step(input, delta)
	_car.animate(session, input, delta)
	_place_car(delta)
	hud.refresh(session, delta)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		_change_gear()
	elif key.physical_keycode == KEY_ESCAPE:
		set_paused(true)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		set_paused(not get_tree().paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		set_paused(true)


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	hud.touch.release_all()
	hud.touch.visible = not paused
	pause_menu.visible = paused


func restart() -> void:
	_new_session()
	_obstacle_view.show_field(session.obstacles)
	set_paused(false)
	_place_car(0.0)
	_snap_view()


func _new_session() -> void:
	session = DriveSession.new(settings.best_lap, settings.steering_assist)
	session.obstacle_hit.connect(_on_obstacle_hit)
	session.wall_hit.connect(func(strength: float) -> void: _camera.add_shake(0.1 + strength * 0.4))
	session.lap_completed.connect(_on_lap_completed)


func _on_obstacle_hit(index: int) -> void:
	_obstacle_view.knock(index, session.forward())
	_camera.add_shake(0.25)


func _on_lap_completed(time: float, is_best: bool) -> void:
	_obstacle_view.restore()
	if is_best:
		settings.best_lap = session.laps.best_lap_time
		settings.save()
		hud.show_message("رکورد تازه! %s" % PersianText.time(time), 4.0)
	else:
		hud.show_message("پایان دور: %s" % PersianText.time(time), 4.0)


func _change_gear() -> void:
	if not session.car.toggle_gear():
		hud.show_message("برای تعویض دنده، خودرو را متوقف کنید")


func _toggle_assist() -> void:
	settings.steering_assist = not settings.steering_assist
	settings.save()
	session.steering_assist = settings.steering_assist
	pause_menu.set_assist(settings.steering_assist)


func _open_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func _keyboard() -> DriveInput:
	var gas := Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)
	var brake := Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	var left := Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	var right := Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	return DriveInput.make(float(gas), float(brake), float(right) - float(left))


func _place_car(delta: float) -> void:
	var at := Vector3(session.position.x, 0.0, session.position.y)
	_car.position = at
	_car.rotation.y = session.yaw
	_camera.follow(at, session.yaw, session.car.speed_kmh(), delta)


## Cancels interpolation after the car teleports.
func _snap_view() -> void:
	_camera.snap(session.yaw)
	_place_car(0.0)
	_car.reset_physics_interpolation()
	_camera.reset_physics_interpolation()


func _fit_screen() -> void:
	var window := Vector2(get_window().size)
	var short_side := minf(window.x, window.y)
	if short_side > 0.0:
		get_viewport().scaling_3d_scale = clampf(RENDER_HEIGHT / short_side, 0.4, 1.0)
	# Keep controls clear of notches and rounded corners.
	var left := 0.0
	var right := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		if screen.x > 0:
			var ratio := get_viewport().get_visible_rect().size.x / screen.x
			left = maxf(0.0, safe.position.x * ratio)
			right = maxf(0.0, (screen.x - safe.end.x) * ratio)
	hud.offset_left = left
	hud.offset_right = -right


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.16, 0.38, 0.75)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.92)
	sky_material.ground_horizon_color = Color(0.72, 0.83, 0.92)
	sky_material.ground_bottom_color = Color(0.3, 0.4, 0.25)
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.72, 0.85)
	environment.ambient_light_energy = 0.7
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.72, 0.83, 0.92)
	environment.fog_density = 0.0011
	environment.fog_sky_affect = 0.0
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_energy = 0.9
	sun.shadow_enabled = false  # a flat shadow under the car is far cheaper
	add_child(sun)
