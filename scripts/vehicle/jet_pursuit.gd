class_name JetPursuit
extends Node3D
## Procedural fighter jet that makes a visible high-speed pass above the player.

const TRIGGER_SPEED_KMH := 180.0
const TRIGGER_SECONDS := 3.0
const ALTITUDE := 34.0
const LEAD_DISTANCE := 22.0
const AUDIO_RATE := 22050
const AUDIO_SILENT_DB := -60.0

var car: CarController
var _fast_seconds := 0.0
var _active := false
var _jet: Node3D
var _engine_glow: OmniLight3D
var _jet_audio: AudioStreamPlayer3D
var _elapsed := 0.0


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
			_elapsed = 0.0
			if _jet == null:
				_build_jet()
			else:
				_jet.visible = true
				if _jet_audio:
					_jet_audio.play()
			print("[CarRush] fighter jet flyover started")
		return

	if car.speed_kmh() < 60.0:
		_active = false
		_fast_seconds = 0.0
		if _jet:
			_jet.visible = false
		if _jet_audio:
			_jet_audio.volume_db = AUDIO_SILENT_DB
			_jet_audio.stop()
		return

	_elapsed += delta
	_update_jet(delta)


func _build_jet() -> void:
	_jet = Node3D.new()
	_jet.name = "TehranFighterJet"
	add_child(_jet)

	var fuselage := _mat(Color(0.34, 0.39, 0.43), 0.72)
	var wing_mat := _mat(Color(0.23, 0.28, 0.32), 0.68)
	var canopy := _mat(Color(0.025, 0.13, 0.2), 0.35)
	var dark := _mat(Color(0.045, 0.055, 0.065), 0.4)
	var glow := _mat(Color(1.0, 0.24, 0.035), 0.1)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.12, 0.015)
	glow.emission_energy_multiplier = 3.0

	# Nose points along local -Z.
	_sphere(_jet, 0.42, Vector3(0, 0, -1.5), fuselage, Vector3(0.8, 0.7, 2.8))
	_box(_jet, Vector3(0.72, 0.58, 3.5), Vector3(0, 0, 0.1), fuselage)
	_sphere(_jet, 0.42, Vector3(0, 0.08, -0.65), canopy, Vector3(0.78, 0.52, 1.05))

	# Swept wings and twin tail fins.
	_box(_jet, Vector3(8.4, 0.16, 1.65), Vector3(0, -0.08, 0.25), wing_mat)
	_box(_jet, Vector3(3.4, 0.13, 1.0), Vector3(0, -0.02, 1.45), wing_mat)
	_box(_jet, Vector3(0.18, 1.25, 1.05), Vector3(-1.0, 0.62, 1.2), fuselage)
	_box(_jet, Vector3(0.18, 1.25, 1.05), Vector3(1.0, 0.62, 1.2), fuselage)
	_box(_jet, Vector3(0.16, 0.72, 1.05), Vector3(0, 0.52, 1.42), wing_mat)

	# Engine exhausts and restrained orange afterburner glow.
	_box(_jet, Vector3(0.38, 0.38, 0.48), Vector3(-0.38, -0.02, 2.0), dark)
	_box(_jet, Vector3(0.38, 0.38, 0.48), Vector3(0.38, -0.02, 2.0), dark)
	_sphere(_jet, 0.18, Vector3(-0.38, 0, 2.28), glow, Vector3(0.75, 0.75, 1.0))
	_sphere(_jet, 0.18, Vector3(0.38, 0, 2.28), glow, Vector3(0.75, 0.75, 1.0))
	_engine_glow = OmniLight3D.new()
	_engine_glow.position = Vector3(0, -0.1, 2.5)
	_engine_glow.light_color = Color(1.0, 0.22, 0.045)
	_engine_glow.light_energy = 1.1
	_engine_glow.omni_range = 8.0
	_engine_glow.shadow_enabled = false
	_jet.add_child(_engine_glow)

	# Spatial jet-engine loop: loud nearby, naturally quieter as the jet moves away.
	_jet_audio = AudioStreamPlayer3D.new()
	_jet_audio.name = "FighterJetEngineAudio"
	_jet_audio.stream = _jet_engine_sound()
	_jet_audio.volume_db = AUDIO_SILENT_DB
	_jet_audio.unit_size = 22.0
	_jet_audio.max_distance = 220.0
	_jet_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_jet.add_child(_jet_audio)
	_jet_audio.play()

	# Small navigation lights.
	_box(_jet, Vector3(0.22, 0.12, 0.18), Vector3(-4.0, 0.0, 0.25), glow)
	var blue := _mat(Color(0.02, 0.18, 1.0), 0.1)
	blue.emission_enabled = true
	blue.emission = Color(0.01, 0.08, 1.0)
	blue.emission_energy_multiplier = 2.0
	_box(_jet, Vector3(0.22, 0.12, 0.18), Vector3(4.0, 0.0, 0.25), blue)


func _update_jet(delta: float) -> void:
	if not is_instance_valid(car) or _jet == null:
		return
	_jet.visible = true
	var forward := car.forward_direction()
	var side := Vector3.UP.cross(forward).normalized()
	# The jet repeatedly sweeps across the road ahead, close enough to feel like a flyby.
	var pass_wave := sin(_elapsed * 0.7) * 38.0
	var target := car.global_position + forward * LEAD_DISTANCE + side * pass_wave + Vector3.UP * (ALTITUDE - 7.0 + sin(_elapsed * 1.8) * 2.0)
	_jet.global_position = _jet.global_position.lerp(target, 1.0 - exp(-1.65 * delta))
	var flight_direction := (forward + side * cos(_elapsed * 0.7) * 0.2).normalized()
	_jet.look_at(_jet.global_position - flight_direction, Vector3.UP)
	_jet.rotate_object_local(Vector3.FORWARD, -sin(_elapsed * 0.7) * 0.12)
	_update_jet_audio()


func _update_jet_audio() -> void:
	if _jet_audio == null or not is_instance_valid(car):
		return
	if not Settings.sound_on:
		_jet_audio.volume_db = AUDIO_SILENT_DB
		return
	var distance := _jet.global_position.distance_to(car.global_position)
	var gain := 0.9 * clampf(1.0 - distance / 190.0, 0.0, 1.0)
	_jet_audio.volume_db = linear_to_db(gain) if gain > 0.001 else AUDIO_SILENT_DB
	_jet_audio.pitch_scale = 0.82 + clampf(1.0 - distance / 190.0, 0.0, 1.0) * 0.48


## Synthesised low turbine rumble with a bright, airy jet whine; no external file needed.
static func _jet_engine_sound() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19007
	var samples := PackedFloat32Array()
	samples.resize(AUDIO_RATE)
	var rumble := 0.0
	for i in AUDIO_RATE:
		var t := float(i) / float(AUDIO_RATE)
		var turbine := sin(TAU * 92.0 * t) * 0.30 + sin(TAU * 184.0 * t + 0.4) * 0.18
		var whine := sin(TAU * 620.0 * t) * 0.12 + sin(TAU * 930.0 * t + 0.7) * 0.07
		var noise := rng.randf_range(-1.0, 1.0)
		rumble = lerpf(rumble, noise, 0.025)
		var airflow := (noise - rumble) * 0.24
		samples[i] = tanh(turbine + whine + airflow) * 0.72
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = AUDIO_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	return stream


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material, scale: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.scale = scale
	parent.add_child(node)


func _mat(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.38
	return material
