class_name CarAudio
extends Node
## Engine, brake, tyre and wind sounds. The loops are synthesised when the game starts,
## so no sound files are needed.

const RATE := 22050
## Speeds (km/h) where the engine shifts to the next gear.
const GEARS: Array[float] = [0.0, 120.0, 260.0, 450.0, 750.0, 1150.0, 1900.0]
const SILENT := -60.0

var engine_low: AudioStreamPlayer
var engine_high: AudioStreamPlayer
var brake_player: AudioStreamPlayer
var wind: AudioStreamPlayer
var _rpm := 0.0


func _ready() -> void:
	engine_low = _player(_engine_loop(55, 1))
	engine_high = _player(_engine_loop(165, 2))
	brake_player = _player(_brake_loop())
	wind = _player(_wind_loop())


## Revolutions from 0 to 1: they climb within a gear and drop at every shift.
static func rpm_for(kmh: float) -> float:
	for i in range(1, GEARS.size()):
		if kmh < GEARS[i] or i == GEARS.size() - 1:
			var within := clampf((kmh - GEARS[i - 1]) / (GEARS[i] - GEARS[i - 1]), 0.0, 1.0)
			return within if i == 1 else 0.35 + 0.65 * within
	return 0.0


func update(car: CarController, delta: float) -> void:
	var on := Settings.sound_on
	var kmh := car.speed_kmh()
	_rpm = lerpf(_rpm, rpm_for(kmh), 1.0 - exp(-12.0 * delta))
	var load_amount := car.throttle_input
	engine_low.pitch_scale = 0.75 + _rpm * 1.25
	engine_high.pitch_scale = 0.55 + _rpm * 0.95
	_volume(engine_low, (0.42 + 0.25 * load_amount - 0.2 * _rpm) if on else 0.0)
	_volume(engine_high, (_rpm * (0.12 + 0.35 * load_amount)) if on else 0.0)
	var hard := car.braking and absf(car.speed) > 3.0
	brake_player.pitch_scale = 0.85 + clampf(kmh / 1900.0, 0.0, 1.0) * 0.35
	_volume(brake_player, (0.55 * clampf(absf(car.speed) / 20.0, 0.3, 1.0)) if on and hard else 0.0)
	wind.pitch_scale = 0.8 + clampf(kmh / 1900.0, 0.0, 1.0) * 0.9
	_volume(wind, 0.7 * pow(clampf(kmh / 1900.0, 0.0, 1.0), 0.7) if on else 0.0)


func _volume(player: AudioStreamPlayer, linear: float) -> void:
	player.volume_db = SILENT if linear < 0.001 else linear_to_db(linear)


func _player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = SILENT
	add_child(player)
	player.play()
	return player


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	return stream


## One second loop: whole numbers of cycles join without a click.
static func _engine_loop(base: int, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var samples := PackedFloat32Array()
	samples.resize(RATE)
	var rumble := 0.0
	for i in RATE:
		var t := float(i) / RATE
		var phase := TAU * base * t
		var tone := sin(phase) + 0.6 * sin(phase * 2.0 + 0.7) + 0.35 * sin(phase * 3.0 + 1.9) \
			+ 0.2 * sin(phase * 5.0 + 0.3) + 0.25 * sin(phase * 0.5)
		var firing := 0.75 + 0.25 * sin(phase * 0.5 + 1.2)
		rumble = lerpf(rumble, rng.randf_range(-1.0, 1.0), 0.18)
		samples[i] = tanh(tone * firing * 0.8 + rumble * 0.35) * 0.55
	return _wav(samples)


## Tyre squeal with road hiss.
static func _brake_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var samples := PackedFloat32Array()
	samples.resize(RATE)
	var low := 0.0
	for i in RATE:
		var t := float(i) / RATE
		var wobble := 5.0 * sin(TAU * 7.0 * t) + 2.0 * sin(TAU * 13.0 * t)
		var squeal := sin(TAU * 1150.0 * t + wobble) + 0.5 * sin(TAU * 1730.0 * t + wobble * 1.5) \
			+ 0.25 * sin(TAU * 2310.0 * t + wobble * 2.0)
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.35)
		samples[i] = squeal * 0.22 + (noise - low) * 0.18 + low * 0.2
	return _wav(samples)


static func _wind_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var count := RATE * 2
	@warning_ignore("integer_division")
	var fade := RATE / 4
	var raw := PackedFloat32Array()
	raw.resize(count + fade)
	var low := 0.0
	for i in raw.size():
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.09)
		raw[i] = low * 1.6
	var samples := raw.slice(0, count)
	for i in fade:  # cross-fade the end into the start
		var k := float(i) / fade
		samples[i] = raw[i] * k + raw[count + i] * (1.0 - k)
	return _wav(samples)
