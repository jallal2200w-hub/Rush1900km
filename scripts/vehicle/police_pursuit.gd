class_name PolicePursuit
extends Node3D
## A lightweight, fictional police pursuit for the first pursuit milestone.

const TRIGGER_SPEED_KMH := 140.0
const TRIGGER_SECONDS := 2.5
const STOP_SPEED_KMH := 4.0
const STOP_SECONDS := 2.0
const FOLLOW_DISTANCE := 14.0

var car: CarController
var hud: Hud
var active := false
var _fast_seconds := 0.0
var _stop_seconds := 0.0
var _clear_message_seconds := 0.0
var _police_visual: Node3D
var _red_light: MeshInstance3D
var _blue_light: MeshInstance3D
var _blink_seconds := 0.0


func update_from_player(delta: float) -> void:
	if car == null or hud == null:
		return
	if _clear_message_seconds > 0.0:
		_clear_message_seconds = maxf(0.0, _clear_message_seconds - delta)
		if _clear_message_seconds == 0.0:
			hud.show_police_alert("", false)
	if not active:
		if _clear_message_seconds > 0.0:
			return
		if car.speed_kmh() >= TRIGGER_SPEED_KMH:
			_fast_seconds += delta
		else:
			_fast_seconds = maxf(0.0, _fast_seconds - delta * 1.5)
		if _fast_seconds >= TRIGGER_SECONDS:
			_start_pursuit()
		return

	if car.speed_kmh() <= STOP_SPEED_KMH:
		_stop_seconds += delta
	else:
		_stop_seconds = 0.0
	if _stop_seconds >= STOP_SECONDS:
		_end_pursuit()
		return
	_follow_player(delta)
	_animate_lights(delta)


func _start_pursuit() -> void:
	active = true
	_stop_seconds = 0.0
	_build_police_car()
	hud.show_police_alert("پلیس: لطفاً سرعت را کم کنید و توقف کنید", true)
	print("[CarRush] police pursuit started")


func _end_pursuit() -> void:
	active = false
	_fast_seconds = 0.0
	_stop_seconds = 0.0
	if _police_visual:
		_police_visual.visible = false
	hud.show_police_alert("آفرین! با توقف، تعقیب پایان یافت", true)
	_clear_message_seconds = 4.0
	print("[CarRush] police pursuit cleared")


func _build_police_car() -> void:
	if _police_visual:
		_police_visual.queue_free()
	_police_visual = Node3D.new()
	_police_visual.name = "PoliceCar"
	add_child(_police_visual)

	var white := _material(Color(0.88, 0.91, 0.94), 0.25)
	var black := _material(Color(0.025, 0.035, 0.055), 0.35)
	var glass := _material(Color(0.025, 0.09, 0.14), 0.15)
	var red := _material(Color(1.0, 0.015, 0.02), 0.1)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.01, 0.01)
	red.emission_energy_multiplier = 3.0
	var blue := _material(Color(0.015, 0.12, 1.0), 0.1)
	blue.emission_enabled = true
	blue.emission = Color(0.015, 0.12, 1.0)
	blue.emission_energy_multiplier = 3.0

	_box(_police_visual, Vector3(2.0, 0.72, 4.6), Vector3(0, 0.66, 0), white)
	_box(_police_visual, Vector3(1.62, 0.72, 2.15), Vector3(0, 1.34, 0.15), glass)
	_box(_police_visual, Vector3(1.92, 0.2, 1.25), Vector3(0, 1.79, 0.15), black)
	_box(_police_visual, Vector3(0.08, 0.16, 0.75), Vector3(0, 1.91, 0.15), black)
	for side in [-1.0, 1.0]:
		_box(_police_visual, Vector3(0.06, 0.25, 0.9), Vector3(side * 1.015, 0.9, -0.15), black)
		_box(_police_visual, Vector3(0.12, 0.18, 0.42), Vector3(side * 0.72, 0.72, -2.32), white)
		_box(_police_visual, Vector3(0.12, 0.18, 0.42), Vector3(side * 0.72, 0.72, 2.32), red)
	_red_light = _box(_police_visual, Vector3(0.42, 0.16, 0.2), Vector3(-0.25, 1.94, 0.15), red)
	_blue_light = _box(_police_visual, Vector3(0.42, 0.16, 0.2), Vector3(0.25, 1.94, 0.15), blue)
	var sign := Label3D.new()
	sign.text = "POLICE"
	sign.font_size = 48
	sign.pixel_size = 0.006
	sign.position = Vector3(0, 2.2, 0.15)
	sign.modulate = Color(0.08, 0.1, 0.15)
	_police_visual.add_child(sign)
	_follow_player(1.0)


func _follow_player(delta: float) -> void:
	var forward := car.forward_direction()
	var target := car.global_position - forward * FOLLOW_DISTANCE
	target.y = 0.05
	if _police_visual.global_position == Vector3.ZERO:
		_police_visual.global_position = target
	else:
		_police_visual.global_position = _police_visual.global_position.lerp(target, 1.0 - exp(-3.5 * delta))
	_police_visual.look_at(_police_visual.global_position + forward, Vector3.UP)


func _animate_lights(delta: float) -> void:
	_blink_seconds += delta
	var red_on := int(_blink_seconds / 0.22) % 2 == 0
	if _red_light:
		_red_light.visible = red_on
	if _blue_light:
		_blue_light.visible = not red_on


func _box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.35
	return material
