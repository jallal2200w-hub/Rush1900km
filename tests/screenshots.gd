extends Node
## Renders reference screenshots (needs a display):
##   godot --path . res://tests/screenshots.tscn -- <output dir>


func _ready() -> void:
	var driver := Driver.new()
	driver.output = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	get_tree().root.add_child.call_deferred(driver)


class Driver extends Node:
	var output: String

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Settings.save_path = "user://screenshot_settings.cfg"
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		await _wait(1.5)
		await _save("menu")
		get_tree().current_scene.settings_button.pressed.emit()
		await _wait(0.3)
		await _save("settings")
		get_tree().change_scene_to_file("res://scenes/game.tscn")
		await _wait(1.0)
		await _save("game_start")
		Input.action_press("accelerate")
		await _wait(5.0)
		Input.action_press("steer_right")
		await _wait(0.4)
		await _save("game_driving")
		Input.action_release("steer_right")
		Input.action_release("accelerate")
		var game := get_tree().current_scene
		var car: CarController = game.car
		car.teleport(game.world.spawn_transform())
		car.set_physics_process(false)
		for view: Array in [["car_front", Vector3(4.5, 1.8, -5.5)], ["car_side", Vector3(7.0, 1.2, 0.0)], ["car_rear", Vector3(-2.6, 1.7, 5.4)]]:
			var camera := Camera3D.new()
			camera.fov = 42.0
			game.add_child(camera)
			camera.global_position = car.global_transform * (view[1] as Vector3)
			camera.look_at(car.global_position + Vector3.UP * 0.7)
			camera.make_current()
			game.controls.hide()
			game.hud.hide()
			await _wait(0.3)
			await _save(view[0])
			camera.queue_free()
		game.camera.make_current()
		game.controls.show()
		game.hud.show()
		game.set_paused(true)
		await _wait(0.4)
		await _save("pause")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.save_path))
		get_tree().quit()

	func _wait(seconds: float) -> void:
		await get_tree().create_timer(seconds, true).timeout

	func _save(file: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(output.path_join(file + ".png"))
		print("saved ", file)
