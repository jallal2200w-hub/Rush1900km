extends SceneTree
## Renders real frames of the game to PNG files and records rendering statistics.
## Needs a display (use xvfb-run on servers). Output folder: build/screenshots

const OUT := "res://build/screenshots"

var stats: PackedStringArray = []


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var settings := GameSettings.new("user://capture.cfg")
	await process_frame
	var menu: Node = (load("res://scenes/boot/boot.tscn") as PackedScene).instantiate()
	menu.set("settings", settings)
	root.add_child(menu)
	await _shot("01_menu")
	menu.queue_free()

	var drive: Node = (load("res://scenes/game/drive.tscn") as PackedScene).instantiate()
	drive.set("settings", settings)
	drive.set("input_override", DriveInput.make())
	root.add_child(drive)
	await _frames(30)
	await _shot("02_start")
	var bot := AutoDriver.new()
	var targets := {"03_stage2": 180.0, "04_stage3": 225.0, "05_stage4": 275.0,
		"06_stage5": 350.0, "07_stage6": 700.0, "08_top_speed": 1050.0}
	for shot_name: String in targets:
		await _drive_until(drive, bot, func(s: DriveSession) -> bool: return s.car.speed_kmh() >= targets[shot_name])
		await _shot(shot_name)
	await _drive_until(drive, bot, func(s: DriveSession) -> bool: return s.should_brake_for_turn())
	await _shot("09_turn_warning")
	await _drive_until(drive, bot, func(s: DriveSession) -> bool: return s.road_position().x > s.track.straight + 500.0)
	await _shot("10_in_turn")
	var starts: PackedFloat32Array = drive.get("session").track.section_starts()
	await _drive_until(drive, bot, func(s: DriveSession) -> bool: return s.road_position().x > starts[1] + 465.0)
	await _shot("11_obstacles")
	drive.call("set_paused", true)
	await _shot("12_pause")
	var file := FileAccess.open("res://build/render_stats.txt", FileAccess.WRITE)
	file.store_string("\n".join(stats) + "\n")
	file.close()
	DirAccess.remove_absolute("user://capture.cfg")
	quit(0)


func _drive_until(drive: Node, bot: AutoDriver, done: Callable) -> void:
	paused = false
	RenderingServer.render_loop_enabled = false
	for i in 60 * 200:
		var session: DriveSession = drive.get("session")
		if done.call(session):
			break
		drive.set("input_override", bot.drive(session))
		await physics_frame
	RenderingServer.render_loop_enabled = true


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(shot_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, shot_name])
	stats.append("%s draw_calls=%d primitives=%d" % [shot_name,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print(stats[-1])
