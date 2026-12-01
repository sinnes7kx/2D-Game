extends Node2D
## Presentation only; no simulated crafting, inventory grants, combat or UI.
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const AMBIENCE = preload("res://scripts/atmosphere_settings_v278.gd")
const ANVIL_STRIKE = preload("res://assets/audio/lanternhaven_anvil_strike.wav")
const FORGE_INTERVAL: float = 2.5
const FORGE_FACE := Vector2(6, -55)
@export_enum("ledger", "forge", "fletcher", "relic") var kind: String = "ledger"
@export var resident_path: NodePath
@export var work_stop: int = 0
var resident: Node
var clock: float = 0.0
var pending: float = 0.0
var active: bool = false
var smith_audio: AudioStreamPlayer2D

func _ready() -> void:
	resident = get_node_or_null(resident_path)
	if kind == "forge":
		smith_audio = AudioStreamPlayer2D.new()
		smith_audio.name = "AnvilStrike"
		smith_audio.stream = ANVIL_STRIKE
		smith_audio.position = FORGE_FACE
		smith_audio.max_distance = 360.0
		smith_audio.attenuation = 1.5
		add_child(smith_audio)

func _process(delta: float) -> void:
	var working: bool = is_instance_valid(resident) and bool(resident.call("is_working_at_stop", work_stop))
	if working != active:
		active = working
		clock = 0.0
		pending = 0.0
		queue_redraw()
	if not active:
		if is_instance_valid(resident) and resident.has_method("set_work_pose"):
			resident.call("set_work_pose", work_stop, Vector2.ZERO)
		if smith_audio != null and smith_audio.playing:
			smith_audio.stop()
		return
	var previous_clock: float = clock
	clock += delta
	if resident.has_method("set_work_pose"):
		resident.call("set_work_pose", work_stop, activity_pose(kind, clock))
	if smith_audio != null:
		_update_smith_audio(previous_clock)
	pending += delta
	var hz: float = PERF.ambient_hz()
	if PERF.due(pending, hz):
		pending = PERF.remainder(pending, hz)
		queue_redraw()

# Rotation (radians), vertical offset (pixels). Align the forge strike with
# the existing audio/spark beat; the other work cues stay gentle and distinct.
static func activity_pose(activity: String, seconds: float) -> Vector2:
	match activity:
		"forge":
			var beat: float = fposmod(seconds, FORGE_INTERVAL)
			var anticipation: float = smoothstep(2.0, 2.48, beat)
			var strike: float = maxf(0.0, 1.0 - beat / 0.38)
			return Vector2(0.055 * strike - 0.035 * anticipation, 2.2 * strike - 1.4 * anticipation)
		"ledger":
			var turn: float = fposmod(seconds, 4.0)
			var bend: float = sin(turn / 0.52 * PI) if turn < 0.52 else 0.0
			return Vector2(0.018 * bend, 1.2 * bend)
		"fletcher":
			return Vector2(0.017 * sin(seconds * 2.5), 0.7 * absf(sin(seconds * 2.5)))
		"relic":
			return Vector2(0.012 * sin(seconds * 1.9), 0.8 * sin(seconds * 1.9))
	return Vector2.ZERO

func _update_smith_audio(previous_clock: float) -> void:
	var gain: float = AMBIENCE.audio_strength()
	if gain <= 0.0:
		if smith_audio.playing:
			smith_audio.stop()
		return
	smith_audio.volume_db = -15.0 + linear_to_db(gain)
	# Start on the next visible hammer beat, then use the same cadence as the sparks.
	var beat: int = floori(clock / FORGE_INTERVAL)
	if beat > floori(previous_clock / FORGE_INTERVAL):
		smith_audio.pitch_scale = [0.97, 1.02, 0.99][posmod(beat, 3)]
		smith_audio.play()

func _draw() -> void:
	if not active:
		return
	match kind:
		"forge":
			# Brief embers from the anvil, not combat particles.
			var beat: float = fposmod(clock, FORGE_INTERVAL)
			if beat < 0.48:
				var age: float = beat / 0.48
				for i in range(5):
					var angle: float = -PI * (0.18 + float(i) * 0.16)
					var at: Vector2 = FORGE_FACE + Vector2(cos(angle), sin(angle)) * (5.0 + age * 29.0) + Vector2(0, age * age * 8.0)
					draw_circle(at, 1.6 * (1.0 - age) + 0.3, Color(1.0, 0.65, 0.28, 1.0 - age))
		"ledger":
			var turn: float = fposmod(clock, 4.0)
			if turn < 0.52:
				var lift: float = sin(turn / 0.52 * PI)
				draw_colored_polygon(PackedVector2Array([Vector2(1, -56), Vector2(17, -59 - lift * 9.0), Vector2(21, -48 - lift * 9.0), Vector2(1, -44)]), Color(0.91, 0.83, 0.65, lift * 0.85))
		"fletcher":
			var pulse: float = maxf(0.0, sin(clock * 2.5))
			draw_line(Vector2(-27, -65), Vector2(27, -66), Color(0.95, 0.85, 0.64, pulse * 0.55), 1.2, true)
		"relic":
			var glint: float = maxf(0.0, sin(clock * 1.9))
			var at: Vector2 = Vector2(-14, -59)
			draw_line(at - Vector2(0, 5), at + Vector2(0, 5), Color(1.0, 0.83, 0.57, glint * 0.8), 1.1, true)
			draw_line(at - Vector2(4, 0), at + Vector2(4, 0), Color(1.0, 0.83, 0.57, glint * 0.8), 1.1, true)
