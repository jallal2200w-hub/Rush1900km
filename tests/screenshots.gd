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
		Settings.cockpit_view = true
		get_tree().change_scene_to_file("res://scenes/game.tscn")
		await _wait(1.0)
		await _save("cockpit_start")
		var game := get_tree().current_scene
		var car: CarController = game.car
		Input.action_press("accelerate")
		await _wait(6.0)
		await _save("cockpit_driving")
		await _wait(16.0)
		await _save("cockpit_top_speed")
		Settings.cockpit_view = false
		Settings.changed.emit()
		await _wait(0.5)
		await _save("chase_top_speed")
		Input.action_release("accelerate")
		_place(game, 600.0)
		Input.action_press("accelerate")
		await _wait(7.0)
		Input.action_release("accelerate")
		Input.action_press("brake")
		await _wait(1.0)
		await _save("braking_skid_marks")
		Input.action_release("brake")
		var city: CityData = game.world.city
		if city.bridges.size() > 0:
			_place(game, city.bridges[0] - 55.0)
			await _wait(0.5)
			await _save("bridge_hadith")
		Settings.cockpit_view = true
		Settings.changed.emit()
		_place(game, maxf(city.milad.x - 2600.0, 10.0))
		await _wait(0.5)
		await _save("cockpit_towards_milad")
		car.teleport(game.world.spawn_transform())
		car.set_physics_process(false)
		Settings.cockpit_view = false
		Settings.changed.emit()
		var tower := Vector3(city.milad.y, 0.0, -city.milad.x)
		var from_road := Vector3(0.0, 35.0, -city.milad.x + 500.0)
		for view: Array in [["car_front", car.global_transform * Vector3(4.5, 1.8, -5.5), car.global_position + Vector3.UP * 0.7, 42.0],
				["car_rear", car.global_transform * Vector3(-2.6, 1.7, 5.4), car.global_position + Vector3.UP * 0.7, 42.0],
				["milad_from_road", from_road, tower + Vector3.UP * 220.0, 42.0],
				["milad_close", tower.lerp(from_road, 650.0 / tower.distance_to(from_road)) + Vector3.UP * 120.0, tower + Vector3.UP * 215.0, 38.0],
				["city_above", Vector3(-140.0, 120.0, -1400.0), Vector3(0.0, 0.0, -1900.0), 60.0]]:
			var camera := Camera3D.new()
			camera.fov = view[3]
			camera.far = 22000.0
			game.add_child(camera)
			camera.global_position = view[1]
			camera.look_at(view[2])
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

	func _place(game: Node, s: float) -> void:
		game.car.teleport(Transform3D(Basis.IDENTITY, Vector3(7.5, 0.05, -s)))
		game.skid_marks.lift()
		game.camera.snap()

	func _wait(seconds: float) -> void:
		await get_tree().create_timer(seconds, true).timeout

	func _save(file: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(output.path_join(file + ".png"))
		print("saved ", file)
