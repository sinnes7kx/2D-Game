@tool
extends Node2D
## Quiet discoveries. The prop is part of the world, not a quest marker.
## Repeated visits are safe: no loot, progression flags, stats or save writes.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const CHIME = preload("res://assets/audio/quiet_rose_chime.wav")
const RIPPLE = preload("res://assets/audio/quiet_water_ripple.wav")
const PAPER = preload("res://assets/audio/quiet_paper_whisper.wav")
const REACTION_SECONDS: float = 4.0
@export_enum("flowers", "bench", "water", "bell", "candle", "book") var kind: String = "flowers"
@export var detail_title: String = "A quiet moment"
@export_multiline var remark: String = ""
@export var memory_key: String = "" # Optional, explicit quest participation.
var active_left: float = 0.0
var redraw_left: float = 0.0
var sound: AudioStreamPlayer2D

func _ready() -> void:
	set_process(false)
	if not Engine.is_editor_hint():
		add_to_group("quiet_world_detail")
		add_to_group("interactable")

# Nearby curiosity does not require the exact right facing direction.
static func reachable(distance: float, facing_dot: float) -> bool:
	return distance <= 105.0 and (distance <= 66.0 or facing_dot >= 0.12)

func interact() -> String:
	if Engine.is_editor_hint() or active_left > 0.0:
		return ""
	active_left = REACTION_SECONDS
	set_process(true)
	queue_redraw()
	var volume: float = SETTINGS.audio_strength()
	if volume > 0.0 and kind in ["bell", "water", "book", "flowers"]:
		if not is_instance_valid(sound):
			sound = AudioStreamPlayer2D.new()
			sound.name = "QuietReply"
			sound.max_distance = 480.0
			sound.max_polyphony = 1
			sound.attenuation = 1.5
			add_child(sound)
		sound.stream = CHIME if kind == "bell" else (RIPPLE if kind == "water" else PAPER)
		sound.volume_db = -10.0 + linear_to_db(maxf(volume, 0.001))
		sound.play()
	return remark

func _process(delta: float) -> void:
	active_left = maxf(0.0, active_left - delta)
	if is_instance_valid(sound) and SETTINGS.audio_strength() <= 0.0:
		sound.stop()
	redraw_left += delta
	var hz: float = PERF.ambient_hz()
	if active_left <= 0.0 or PERF.due(redraw_left, hz):
		redraw_left = PERF.remainder(redraw_left, hz)
		queue_redraw()
	if active_left <= 0.0:
		set_process(false)

func _draw() -> void:
	# Hand-authored miniature silhouettes; no idle ring, exclamation mark,
	# prompt, animated billboard, or interaction collision.
	var stone: Color = Color("5e5664")
	var edge: Color = Color("a3939b")
	var shade: Color = Color("292630")
	draw_set_transform(Vector2(0, 7), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 24.0, Color(0.10, 0.08, 0.13, 0.45))
	draw_set_transform(Vector2.ZERO)
	match kind:
		"flowers":
			for i in range(5):
				var x: float = float(i - 2) * 7.0
				var y: float = -9.0 - float(posmod(i * 7, 4)) * 4.0
				draw_line(Vector2(x * 0.4, 5), Vector2(x, y), Color("626d5b"), 2.0, true)
				draw_circle(Vector2(x, y), 5.0, Color("927487"))
				draw_circle(Vector2(x - 1, y - 2), 2.5, Color("c2a0ae"))
		"bench":
			draw_rect(Rect2(-25, -5, 50, 11), stone)
			draw_rect(Rect2(-25, -8, 50, 5), edge)
			draw_rect(Rect2(-21, 5, 7, 9), shade)
			draw_rect(Rect2(14, 5, 7, 9), shade)
		"water":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 24.0, stone)
			draw_circle(Vector2.ZERO, 20.0, Color("455963"))
			draw_arc(Vector2.ZERO, 23.0, PI, TAU, 28, edge, 2.0, true)
			draw_set_transform(Vector2.ZERO)
		"bell":
			draw_line(Vector2(0, -28), Vector2(0, -15), edge, 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(-5,-19),Vector2(5,-19),Vector2(9,-7),Vector2(15,-3),Vector2(-15,-3),Vector2(-9,-7)]), Color("837363"))
			draw_line(Vector2(-15, -3), Vector2(15, -3), Color("c0a184"), 2.0, true)
			draw_circle(Vector2(0, 0), 3.0, edge)
		"candle":
			draw_rect(Rect2(-12, 0, 24, 5), stone)
			draw_rect(Rect2(-5, -17, 10, 17), Color("b9a693"))
			draw_line(Vector2(0, -17), Vector2(0, -21), shade, 2.0, true)
		"book":
			draw_colored_polygon(PackedVector2Array([Vector2(-18,1),Vector2(-16,-13),Vector2(0,-9),Vector2(16,-13),Vector2(18,1),Vector2(0,5)]), Color("a99b89"))
			draw_line(Vector2(0,-9), Vector2(0,5), shade, 2.0, true)
			for i in range(3):
				var y: float = -8.0 + float(i) * 3.0
				draw_line(Vector2(-13,y), Vector2(-4,y+2), Color("63535c"), 1.0)
				draw_line(Vector2(4,y+2), Vector2(13,y), Color("63535c"), 1.0)
	if active_left <= 0.0 or Engine.is_editor_hint():
		return
	var strength: float = SETTINGS.strength()
	if strength <= 0.0:
		return
	var age: float = REACTION_SECONDS - active_left
	var fade: float = minf(1.0, active_left / 0.9) * strength
	if kind == "water":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		for i in range(3):
			var phase: float = fposmod(age * 0.55 + float(i) * 0.33, 1.0)
			draw_arc(Vector2.ZERO, 9.0 + phase * 39.0, 0.0, TAU, 32, Color(0.78, 0.85, 0.88, sin(phase * PI) * fade * 0.45), 1.4, true)
		draw_set_transform(Vector2.ZERO)
	elif kind == "candle":
		var flame: Vector2 = Vector2(0, -23.0 - sin(age * 5.0) * 1.1)
		draw_circle(flame, 17.0, Color(0.95, 0.58, 0.29, 0.10 * fade))
		draw_circle(flame, 4.0, Color(0.98, 0.82, 0.58, fade))
	elif kind in ["flowers", "bell"]:
		var count: int = 3 if PERF.profile == PERF.Profile.LOW else 6
		for i in range(count):
			var t: float = fposmod(age * 0.30 + float(i) / float(count), 1.0)
			var at: Vector2 = Vector2(sin(float(i) * 2.4 + age) * 17.0, -9.0 - t * 38.0)
			draw_circle(at, 1.5, Color(0.91, 0.78, 0.88, sin(t * PI) * fade * 0.6))
