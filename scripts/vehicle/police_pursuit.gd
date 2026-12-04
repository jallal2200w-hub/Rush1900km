class_name PolicePursuit
extends Node3D
## A lightweight, fictional police pursuit for the first pursuit milestone.

const TRIGGER_SPEED_KMH := 140.0
const TRIGGER_SECONDS := 2.5
const STOP_SPEED_KMH := 4.0
const STOP_SECONDS := 2.0
const FOLLOW_DISTANCE := 14.0
const SIREN_RATE := 22050
const HELICOPTER_DELAY := 6.0
const HELICOPTER_HEIGHT := 12.0

var car: CarController
var hud: Hud
var active := false
var _fast_seconds := 0.0
var _stop_seconds := 0.0
var _clear_message_seconds := 0.0
var _police_visual: Node3D
var _red_light: MeshInstance3D
var _blue_light: MeshInstance3D
var _siren: AudioStreamPlayer3D
var _blink_seconds := 0.0
var _helicopter_seconds := 0.0
var _helicopter_visual: Node3D
var _main_rotor: Node3D
var _tail_rotor: Node3D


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
	_helicopter_seconds += delta
	if _helicopter_seconds >= HELICOPTER_DELAY:
		if _helicopter_visual == null:
			_build_helicopter()
		else:
			_helicopter_visual.visible = true
		_follow_helicopter(delta)
	if _siren:
		_siren.stream_paused = not Settings.sound_on


func _start_pursuit() -> void:
	active = true
	_stop_seconds = 0.0
	_helicopter_seconds = 0.0
	_build_police_car()
	hud.show_police_alert("پلیس: لطفاً سرعت را کم کنید و توقف کنید", true)
	if _siren and Settings.sound_on:
		_siren.play()
	print("[CarRush] police pursuit started")


func _end_pursuit() -> void:
	active = false
	_fast_seconds = 0.0
	_stop_seconds = 0.0
	if _police_visual:
		_police_visual.visible = false
	if _siren:
		_siren.stop()
	if _helicopter_visual:
		_helicopter_visual.visible = false
	_helicopter_seconds = 0.0
	hud.show_police_alert("آفرین! با توقف، تعقیب پایان یافت", true)
	_clear_message_seconds = 4.0
	print("[CarRush] police pursuit cleared")


func _build_police_car() -> void:
	if _police_visual:
		_police_visual.queue_free()
	_police_visual = Node3D.new()
	_police_visual.name = "PoliceCar"
	add_child(_police_visual)

	var white := _material(Color(0.91, 0.93, 0.96), 0.3)
	var black := _material(Color(0.018, 0.025, 0.04), 0.35)
	var glass := _material(Color(0.025, 0.09, 0.14), 0.15)
	var blue_body := _material(Color(0.025, 0.12, 0.34), 0.25)
	var rubber := _material(Color(0.012, 0.014, 0.018), 0.0)
	var chrome := _material(Color(0.55, 0.62, 0.68), 0.85)
	var headlight := _material(Color(0.8, 0.92, 1.0), 0.1)
	headlight.emission_enabled = true
	headlight.emission = Color(0.65, 0.82, 1.0)
	headlight.emission_energy_multiplier = 1.2
	var red := _material(Color(1.0, 0.015, 0.02), 0.1)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.01, 0.01)
	red.emission_energy_multiplier = 3.5
	var blue := _material(Color(0.015, 0.12, 1.0), 0.1)
	blue.emission_enabled = true
	blue.emission = Color(0.015, 0.12, 1.0)
	blue.emission_energy_multiplier = 3.5

	# Main sedan body, cabin, bumpers and blue police side stripe.
	_box(_police_visual, Vector3(2.02, 0.72, 4.65), Vector3(0, 0.66, 0), white)
	_box(_police_visual, Vector3(1.66, 0.74, 2.2), Vector3(0, 1.35, 0.12), glass)
	_box(_police_visual, Vector3(1.95, 0.18, 1.35), Vector3(0, 1.82, 0.12), black)
	_box(_police_visual, Vector3(2.08, 0.18, 0.22), Vector3(0, 0.38, -2.35), black)
	_box(_police_visual, Vector3(2.08, 0.18, 0.22), Vector3(0, 0.38, 2.35), chrome)
	_box(_police_visual, Vector3(0.045, 0.28, 2.45), Vector3(-1.025, 0.78, 0), blue_body)
	_box(_police_visual, Vector3(0.045, 0.28, 2.45), Vector3(1.025, 0.78, 0), blue_body)
	_box(_police_visual, Vector3(1.8, 0.08, 0.08), Vector3(0, 0.92, -2.36), chrome)

	# Four detailed wheels with metallic hubs.
	for side in [-1.0, 1.0]:
		for axle in [-1.48, 1.48]:
			_cylinder(_police_visual, 0.37, 0.2, Vector3(side * 1.02, 0.39, axle), rubber, PI * 0.5)
			_cylinder(_police_visual, 0.19, 0.205, Vector3(side * 1.03, 0.39, axle), chrome, PI * 0.5)
		_box(_police_visual, Vector3(0.07, 0.22, 0.78), Vector3(side * 1.04, 0.91, -0.15), black)

	# Headlights and rear lamps.
	for side in [-1.0, 1.0]:
		_box(_police_visual, Vector3(0.48, 0.18, 0.07), Vector3(side * 0.58, 0.72, -2.36), headlight)
		_box(_police_visual, Vector3(0.42, 0.16, 0.07), Vector3(side * 0.58, 0.72, 2.36), red)

	# Roof light bar and alternating emergency lights.
	_box(_police_visual, Vector3(1.18, 0.08, 0.28), Vector3(0, 1.91, 0.12), black)
	_red_light = _box(_police_visual, Vector3(0.43, 0.18, 0.24), Vector3(-0.3, 2.04, 0.12), red)
	_blue_light = _box(_police_visual, Vector3(0.43, 0.18, 0.24), Vector3(0.3, 2.04, 0.12), blue)
	var sign := Label3D.new()
	sign.text = "POLICE"
	sign.font_size = 48
	sign.pixel_size = 0.006
	sign.position = Vector3(0, 1.55, -1.02)
	sign.rotation.y = PI
	sign.modulate = Color(0.08, 0.1, 0.15)
	_police_visual.add_child(sign)

	if _siren == null:
		_siren = AudioStreamPlayer3D.new()
		_siren.name = "PoliceSiren"
		_siren.stream = _make_siren()
		_siren.volume_db = -7.0
		_siren.max_distance = 90.0
		_siren.unit_size = 18.0
		add_child(_siren)
	_siren.global_position = _police_visual.global_position
	_siren.stream_paused = not Settings.sound_on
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
	if _siren:
		_siren.global_position = _police_visual.global_position + Vector3(0, 1.5, 0)


func _animate_lights(delta: float) -> void:
	_blink_seconds += delta
	var red_on := int(_blink_seconds / 0.22) % 2 == 0
	if _red_light:
		_red_light.visible = red_on
	if _blue_light:
		_blue_light.visible = not red_on



func _build_helicopter() -> void:
	_helicopter_visual = Node3D.new()
	_helicopter_visual.name = "PoliceHelicopter"
	add_child(_helicopter_visual)
	var body := _material(Color(0.055, 0.12, 0.19), 0.55)
	var glass := _material(Color(0.015, 0.12, 0.19), 0.25)
	var metal := _material(Color(0.28, 0.34, 0.39), 0.8)
	var rotor := _material(Color(0.035, 0.045, 0.055), 0.35)
	var red := _material(Color(1.0, 0.02, 0.015), 0.1)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.01, 0.005)
	red.emission_energy_multiplier = 2.5
	var blue := _material(Color(0.015, 0.12, 1.0), 0.1)
	blue.emission_enabled = true
	blue.emission = Color(0.01, 0.1, 1.0)
	blue.emission_energy_multiplier = 2.5

	# Rounded helicopter fuselage and cockpit glazing.
	_sphere(_helicopter_visual, 0.82, Vector3(0, 0.0, 0.0), body, Vector3(1.0, 0.88, 1.65))
	_sphere(_helicopter_visual, 0.61, Vector3(0, 0.12, -0.83), glass, Vector3(1.0, 0.82, 0.92))
	_box(_helicopter_visual, Vector3(0.12, 0.1, 2.8), Vector3(0, 0.1, 2.05), metal)
	_box(_helicopter_visual, Vector3(0.12, 0.78, 0.55), Vector3(0, 0.35, 3.25), body)
	_box(_helicopter_visual, Vector3(2.0, 0.09, 0.12), Vector3(0, -0.72, 0.1), metal)
	_box(_helicopter_visual, Vector3(0.1, 0.08, 1.5), Vector3(-0.88, -0.72, 0.0), metal)
	_box(_helicopter_visual, Vector3(0.1, 0.08, 1.5), Vector3(0.88, -0.72, 0.0), metal)
	_box(_helicopter_visual, Vector3(0.24, 0.12, 0.24), Vector3(0, 0.88, 0), metal)

	# Spinning main rotor and tail rotor.
	_main_rotor = Node3D.new()
	_main_rotor.position = Vector3(0, 0.98, 0)
	_helicopter_visual.add_child(_main_rotor)
	_box(_main_rotor, Vector3(8.0, 0.07, 0.22), Vector3.ZERO, rotor)
	_box(_main_rotor, Vector3(0.22, 0.07, 8.0), Vector3.ZERO, rotor)
	_tail_rotor = Node3D.new()
	_tail_rotor.position = Vector3(0, 0.38, 3.38)
	_helicopter_visual.add_child(_tail_rotor)
	_box(_tail_rotor, Vector3(1.35, 0.09, 0.12), Vector3.ZERO, rotor)
	_box(_tail_rotor, Vector3(0.12, 0.09, 1.35), Vector3.ZERO, rotor)
	_box(_helicopter_visual, Vector3(0.16, 0.14, 0.16), Vector3(-0.72, 0.42, 0.0), red)
	_box(_helicopter_visual, Vector3(0.16, 0.14, 0.16), Vector3(0.72, 0.42, 0.0), blue)
	var spotlight := SpotLight3D.new()
	spotlight.name = "SearchLight"
	spotlight.position = Vector3(0, -0.45, -0.2)
	spotlight.rotation.x = PI * 0.5
	spotlight.light_color = Color(0.78, 0.88, 1.0)
	spotlight.light_energy = 1.8
	spotlight.spot_range = 28.0
	spotlight.spot_angle = 32.0
	_helicopter_visual.add_child(spotlight)
	_follow_helicopter(0.0)
	print("[CarRush] police helicopter deployed")


func _follow_helicopter(delta: float) -> void:
	if _helicopter_visual == null or car == null:
		return
	var forward := car.forward_direction()
	var target := car.global_position - forward * 5.0 + Vector3.UP * HELICOPTER_HEIGHT
	_helicopter_visual.global_position = _helicopter_visual.global_position.lerp(target, 1.0 - exp(-1.8 * delta)) if delta > 0.0 else target
	_helicopter_visual.look_at(_helicopter_visual.global_position + forward, Vector3.UP)
	if _main_rotor:
		_main_rotor.rotate_y(delta * 28.0)
	if _tail_rotor:
		_tail_rotor.rotate_z(delta * 35.0)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material, scale: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.scale = scale
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, rotation_x: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.rotation.z = rotation_x
	parent.add_child(instance)
	return instance


func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.32
	return material


## A synthesized alternating two-tone siren; no external sound file is required.
static func _make_siren() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(SIREN_RATE)
	for i in SIREN_RATE:
		var t := float(i) / SIREN_RATE
		var frequency := 690.0 + 260.0 * (0.5 + 0.5 * sin(TAU * 1.35 * t))
		var phase := TAU * (690.0 * t + 260.0 * (t * 0.5 - sin(TAU * 1.35 * t) / (TAU * 1.35) * 0.5))
		samples[i] = sin(phase) * 0.28 + sin(phase * 2.0) * 0.07
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SIREN_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	return stream
