extends Node2D
## Rare, silent, purely ambient fountain event. No pickups or gameplay state.
const PERF = preload("res://scripts/performance_profiles_v230.gd")
@export var minimum_wait: float = 100.0
@export var maximum_wait: float = 220.0
const DURATION: float = 13.0
const MODES: Array[String] = ["violet_lights", "silver_ripples", "ember_moths"]
var mode: String = ""
var previous_mode: String = ""
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var wait_left: float = 0.0
var active_left: float = 0.0
var accumulated: float = 0.0

func _ready() -> void:
	rng.randomize()
	_schedule()

func _schedule() -> void:
	wait_left = rng.randf_range(minimum_wait, maxf(minimum_wait, maximum_wait))

func begin_event(requested: String = "") -> bool:
	if active_left > 0.0 or (not requested.is_empty() and not MODES.has(requested)):
		return false
	if requested.is_empty():
		var choices: Array[String] = MODES.duplicate()
		choices.erase(previous_mode)
		mode = choices[rng.randi_range(0, choices.size() - 1)]
	else:
		mode = requested
	previous_mode = mode
	accumulated = 0.0
	active_left = DURATION
	queue_redraw()
	return true

func _process(delta: float) -> void:
	if active_left <= 0.0:
		wait_left -= delta
		if wait_left <= 0.0:
			begin_event()
		return
	active_left = maxf(0.0, active_left - delta)
	if active_left <= 0.0:
		mode = ""
		accumulated = 0.0
		_schedule()
		queue_redraw()
		return
	accumulated += delta
	var hz: float = PERF.ambient_hz()
	if PERF.due(accumulated, hz):
		accumulated = PERF.remainder(accumulated, hz)
		queue_redraw()

func _draw() -> void:
	if active_left <= 0.0:
		return
	var age: float = DURATION - active_left
	var fade: float = minf(1.0, minf(age / 2.5, active_left / 3.5))
	if mode == "silver_ripples":
		_draw_ripples(age, fade)
		return
	if mode == "ember_moths":
		_draw_moths(age, fade)
		return
	var count: int = 5 if PERF.profile == PERF.Profile.LOW else 9
	for i in range(count):
		var angle: float = float(i) * TAU / float(count) + age * 0.35
		var radius: float = 44.0 + 8.0 * sin(age * 0.8 + float(i))
		var at: Vector2 = Vector2(cos(angle) * radius, sin(angle) * radius * 0.45 - 18.0 - age * 4.0)
		var pulse: float = (0.65 + 0.35 * sin(age * 2.0 + float(i))) * fade
		draw_circle(at, 6.0, Color(0.56, 0.43, 0.78, 0.12 * pulse))
		draw_circle(at, 2.1, Color(0.87, 0.77, 1.0, 0.85 * pulse))

func _draw_ripples(age: float, fade: float) -> void:
	var count: int = 3 if PERF.profile == PERF.Profile.LOW else 5
	draw_set_transform(Vector2(0, -18), 0.0, Vector2(1.0, 0.44))
	for i in range(count):
		var progress: float = fposmod(age * 0.28 + float(i) / float(count), 1.0)
		var radius: float = 12.0 + progress * 77.0
		var strength: float = sin(progress * PI) * fade
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.76, 0.89, 0.94, strength * 0.55), 1.5, true)
	draw_set_transform(Vector2.ZERO)

func _draw_moths(age: float, fade: float) -> void:
	var count: int = 4 if PERF.profile == PERF.Profile.LOW else 8
	for i in range(count):
		var a: float = float(i) * TAU / float(count) - age * 0.45
		var radius: float = 36.0 + 8.0 * sin(age * 1.1 + float(i))
		var at: Vector2 = Vector2(cos(a) * radius, sin(a) * radius * 0.48 - 22.0 - age * 4.0)
		var wing: float = 2.0 + 2.0 * absf(sin(age * 10.0 + float(i)))
		draw_circle(at, 5.0, Color(0.91, 0.56, 0.23, fade * 0.12))
		draw_line(at - Vector2(wing, 2), at, Color(1.0, 0.72, 0.38, fade * 0.8), 1.4, true)
		draw_line(at, at + Vector2(wing, -2), Color(1.0, 0.72, 0.38, fade * 0.8), 1.4, true)
