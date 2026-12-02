extends Node2D
## Room-local forge activity. No score, loot RNG, collision or save mutations.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const TEXTURES = preload("res://scripts/atmosphere_textures_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
@export var smith_path: NodePath
@export var anvil_offset: Vector2 = Vector2(70, 0)
@onready var smith: Node2D = get_node_or_null(smith_path) as Node2D
var hammer: AudioStreamPlayer2D
var crackle: AudioStreamPlayer2D
var clock: float = 0.0
var pending: float = 0.0
var work_clock: float = 0.0
var spark_age: float = 2.0
var strike_index: int = 0
static var cached_strike: AudioStreamWAV

# A short, damped, inharmonic metallic impact, not a pitched loop or music.
static func strike_stream() -> AudioStreamWAV:
	if cached_strike != null:
		return cached_strike
	const RATE: int = 16000
	const COUNT: int = 4800
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(COUNT * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33517
	for i in range(COUNT):
		var t: float = float(i) / RATE
		var attack: float = minf(1.0, t * 850.0)
		var noise: float = rng.randf_range(-1.0, 1.0) * exp(-t * 95.0)
		var metal: float = (sin(TAU * 873.0 * t) * 0.23 + sin(TAU * 1421.0 * t) * 0.19 + sin(TAU * 2387.0 * t) * 0.10) * exp(-t * 24.0)
		var sample: float = attack * (noise * 0.23 + metal) * minf(1.0, float(COUNT - 1 - i) / 160.0)
		pcm.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	cached_strike = AudioStreamWAV.new()
	cached_strike.format = AudioStreamWAV.FORMAT_16_BITS
	cached_strike.mix_rate = RATE
	cached_strike.data = pcm
	return cached_strike

func _ready() -> void:
	z_index = 2
	hammer = AudioStreamPlayer2D.new()
	hammer.name = "ForgeStrike"
	hammer.stream = strike_stream()
	hammer.position = anvil_offset
	hammer.max_distance = 450.0
	hammer.attenuation = 1.6
	hammer.max_polyphony = 1
	add_child(hammer)
	crackle = AudioStreamPlayer2D.new()
	crackle.name = "ForgeEmbers"
	crackle.stream = preload("res://scripts/lanternhaven_cozy_v291.gd").fire_stream()
	crackle.max_distance = 400.0
	crackle.attenuation = 1.8
	crackle.max_polyphony = 1
	add_child(crackle)

func working() -> bool:
	return is_instance_valid(smith) and bool(smith.call("is_working_at_stop", 0))

func _process(delta: float) -> void:
	clock += delta
	spark_age += delta
	var gain: float = SETTINGS.audio_strength()
	if gain > 0.0 and is_visible_in_tree():
		crackle.volume_db = -34.0 + linear_to_db(gain)
		hammer.volume_db = -24.0 + linear_to_db(gain)
		if not crackle.playing:
			crackle.play()
	else:
		crackle.stop()
		hammer.stop()
	if working():
		work_clock += delta
		var phase: float = fmod(work_clock, 2.8)
		var gesture: float = sin(clampf(phase / 0.65, 0.0, 1.0) * PI)
		smith.call("set_work_pose", 0, Vector2(-0.09 * gesture, -2.0 * gesture))
		if phase >= 0.65 and phase - delta < 0.65:
			strike_index += 1
			spark_age = 0.0
			if gain > 0.0 and is_visible_in_tree():
				hammer.pitch_scale = 0.95 + float(strike_index % 5) * 0.025
				hammer.play()
	else:
		work_clock = 0.0
		if is_instance_valid(smith):
			smith.call("set_work_pose", 0, Vector2.ZERO)
	pending += delta
	if PERF.due(pending, PERF.ambient_hz()):
		pending = PERF.remainder(pending, PERF.ambient_hz())
		queue_redraw()

func _draw() -> void:
	var strength: float = SETTINGS.strength()
	if strength <= 0.0:
		return
	var flicker: float = 0.85 + 0.10 * sin(clock * 5.2) + 0.05 * sin(clock * 11.7)
	draw_texture_rect(TEXTURES.dust(), Rect2(-52, -36, 104, 72), false, Color(1.0, 0.34, 0.09, strength * 0.26 * flicker))
	for i in range(5):
		var t: float = fmod(clock * (0.32 + float(i) * 0.04) + float(i) * 0.29, 1.0)
		var pos: Vector2 = Vector2(sin(float(i) * 9.0 + t * 3.0) * 14.0, -t * 43.0)
		draw_texture_rect(TEXTURES.dust(), Rect2(pos - Vector2.ONE * 3.0, Vector2.ONE * 6.0), false, Color(1.0, 0.56, 0.19, sin(t * PI) * strength * 0.72))
	if spark_age < 0.62:
		var fade: float = (1.0 - spark_age / 0.62) * strength
		for i in range(8):
			var angle: float = -PI + float(i) * PI / 7.0
			var velocity: Vector2 = Vector2.from_angle(angle) * (48.0 + float((i * 13 + strike_index) % 35))
			var pos: Vector2 = anvil_offset + velocity * spark_age + Vector2(0, 88.0 * spark_age * spark_age)
			draw_line(pos - velocity * 0.025, pos, Color(1.0, 0.68, 0.26, fade), 1.4, true)

func _exit_tree() -> void:
	for voice in [hammer, crackle]:
		if is_instance_valid(voice):
			voice.stop()
