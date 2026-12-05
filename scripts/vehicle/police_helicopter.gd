class_name PoliceHelicopter
extends Node3D
## Procedural low-poly police helicopter that follows the player during a pursuit.

const TRIGGER_SPEED_KMH := 140.0
const TRIGGER_SECONDS := 2.5
const STOP_SPEED_KMH := 4.0
const STOP_SECONDS := 2.0
const DEPLOY_DELAY := 6.0
const FOLLOW_HEIGHT := 14.0
const FOLLOW_DISTANCE := 7.0
const AUDIO_RATE := 22050
const AUDIO_SILENT_DB := -60.0

var car: CarController
var _fast_seconds := 0.0
var _stop_seconds := 0.0
var _deploy_seconds := 0.0
var _active := false
var _helicopter: Node3D
var _main_rotor: Node3D
var _tail_rotor: Node3D
var _search_light: SpotLight3D
var _rotor_audio: AudioStreamPlayer3D


func _process(delta: float) -> void:
	if not is_instance_valid(car):
		return
	if not _active:
		if car.speed_kmh() >= TRIGGER_SPEED_KMH:
			_fast_seconds += delta
		else:
			_fast_seconds = maxf(0.0, _fast_seconds - delta * 1.5)
		if _fast_seconds >= TRIGGER_SECONDS:
			_active = true
			_deploy_seconds = 0.0
			print("[CarRush] helicopter pursuit requested")
		return

	if car.speed_kmh() <= STOP_SPEED_KMH:
		_stop_seconds += delta
	else:
		_stop_seconds = 0.0
	if _stop_seconds >= STOP_SECONDS:
		_end_pursuit()
		return

	_deploy_seconds += delta
	if _helicopter == null and _deploy_seconds >= DEPLOY_DELAY:
		_build_helicopter()
	if _helicopter:
		_helicopter.visible = true
		_follow_helicopter(delta)
		_update_rotor_audio()


func _end_pursuit() -> void:
	_active = false
	_fast_seconds = 0.0
	_stop_seconds = 0.0
	_deploy_seconds = 0.0
	if _helicopter:
		_helicopter.visible = false
	if _rotor_audio:
		_rotor_audio.volume_db = AUDIO_SILENT_DB
		_rotor_audio.stop()
	print("[CarRush] helicopter pursuit ended")


func _build_helicopter() -> void:
	_helicopter = Node3D.new()
	_helicopter.name = "PoliceHelicopter"
	add_child(_helicopter)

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

	# Fuselage, cockpit, tail boom and tail fin.
	_sphere(_helicopter, 0.82, Vector3(0, 0.0, 0.0), body, Vector3(1.0, 0.88, 1.65))
	_sphere(_helicopter, 0.61, Vector3(0, 0.12, -0.83), glass, Vector3(1.0, 0.82, 0.92))
	_box(_helicopter, Vector3(0.12, 0.1, 2.8), Vector3(0, 0.1, 2.05), metal)
	_box(_helicopter, Vector3(0.12, 0.78, 0.55), Vector3(0, 0.35, 3.25), body)
	# Landing skids.
	_box(_helicopter, Vector3(2.0, 0.09, 0.12), Vector3(0, -0.72, 0.1), metal)
	_box(_helicopter, Vector3(0.1, 0.08, 1.5), Vector3(-0.88, -0.72, 0.0), metal)
	_box(_helicopter, Vector3(0.1, 0.08, 1.5), Vector3(0.88, -0.72, 0.0), metal)
	_box(_helicopter, Vector3(0.24, 0.12, 0.24), Vector3(0, 0.88, 0), metal)

	# Main rotor and tail rotor are separate moving nodes.
	_main_rotor = Node3D.new()
	_main_rotor.name = "MainRotor"
	_main_rotor.position = Vector3(0, 0.98, 0)
	_helicopter.add_child(_main_rotor)
	_box(_main_rotor, Vector3(8.0, 0.07, 0.22), Vector3.ZERO, rotor)
	_box(_main_rotor, Vector3(0.22, 0.07, 8.0), Vector3.ZERO, rotor)
	_tail_rotor = Node3D.new()
	_tail_rotor.name = "TailRotor"
	_tail_rotor.position = Vector3(0, 0.38, 3.38)
	_helicopter.add_child(_tail_rotor)
	_box(_tail_rotor, Vector3(1.35, 0.09, 0.12), Vector3.ZERO, rotor)
	_box(_tail_rotor, Vector3(0.12, 0.09, 1.35), Vector3.ZERO, rotor)

	# Red/blue police beacons and a downward search light.
	_box(_helicopter, Vector3(0.16, 0.14, 0.16), Vector3(-0.72, 0.42, 0.0), red)
	_box(_helicopter, Vector3(0.16, 0.14, 0.16), Vector3(0.72, 0.42, 0.0), blue)
	_search_light = SpotLight3D.new()
	_search_light.name = "SearchLight"
	_search_light.position = Vector3(0, -0.45, -0.2)
	_search_light.rotation.x = PI * 0.5
	_search_light.light_color = Color(0.78, 0.88, 1.0)
	_search_light.light_energy = 1.8
	_search_light.spot_range = 28.0
	_search_light.spot_angle = 32.0
	_search_light.shadow_enabled = false
	_helicopter.add_child(_search_light)

	# Spatial rotor and engine sound, synthesised locally (no external audio file).
	_rotor_audio = AudioStreamPlayer3D.new()
	_rotor_audio.name = "RotorAndEngineAudio"
	_rotor_audio.stream = _rotor_sound()
	_rotor_audio.volume_db = AUDIO_SILENT_DB
	_rotor_audio.unit_size = 12.0
	_rotor_audio.max_distance = 110.0
	_rotor_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_helicopter.add_child(_rotor_audio)
	_rotor_audio.play()

	_follow_helicopter(0.0)
	print("[CarRush] police helicopter deployed")


func _follow_helicopter(delta: float) -> void:
	if _helicopter == null or not is_instance_valid(car):
		return
	var forward := car.forward_direction()
	var target := car.global_position - forward * FOLLOW_DISTANCE + Vector3.UP * FOLLOW_HEIGHT
	if delta > 0.0:
		_helicopter.global_position = _helicopter.global_position.lerp(target, 1.0 - exp(-1.8 * delta))
	else:
		_helicopter.global_position = target
	_helicopter.look_at(_helicopter.global_position + forward, Vector3.UP)
	_main_rotor.rotate_y(delta * 28.0)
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


func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.32
	return material


func _update_rotor_audio() -> void:
	if _rotor_audio == null or not is_instance_valid(car):
		return
	if not Settings.sound_on:
		_rotor_audio.volume_db = AUDIO_SILENT_DB
		return
	if not _rotor_audio.playing:
		_rotor_audio.play()
	var distance := _helicopter.global_position.distance_to(car.global_position)
	var distance_gain := clampf(1.0 - distance / 105.0, 0.0, 1.0)
	var gain := 0.62 * distance_gain
	_rotor_audio.volume_db = linear_to_db(gain) if gain > 0.001 else AUDIO_SILENT_DB


## A looping, pulsing rotor wash with a low engine rumble; generated once at startup.
static func _rotor_sound() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900
	var samples := PackedFloat32Array()
	samples.resize(AUDIO_RATE)
	var low_noise := 0.0
	for i in AUDIO_RATE:
		var t := float(i) / float(AUDIO_RATE)
		var pulse := 0.58 + 0.42 * pow(0.5 + 0.5 * sin(TAU * 18.0 * t), 2.0)
		var engine := sin(TAU * 72.0 * t) * 0.38 + sin(TAU * 144.0 * t + 0.4) * 0.16
		var blade := sin(TAU * 360.0 * t) * 0.12 + sin(TAU * 720.0 * t + 0.8) * 0.06
		var noise := rng.randf_range(-1.0, 1.0)
		low_noise = lerpf(low_noise, noise, 0.035)
		var wash := (noise - low_noise) * 0.34 + low_noise * 0.12
		samples[i] = clampf((engine + blade + wash) * pulse * 0.72, -1.0, 1.0)
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = AUDIO_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	return stream
