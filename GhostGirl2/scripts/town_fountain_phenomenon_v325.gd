extends Node2D
## Rare, silent, purely ambient fountain event. No pickups or gameplay state.
const PERF = preload("res://scripts/performance_profiles_v230.gd")
@export var minimum_wait: float = 100.0
@export var maximum_wait: float = 220.0
const DURATION: float = 13.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var wait_left: float = 0.0
var active_left: float = 0.0
var accumulated: float = 0.0

func _ready() -> void:
	rng.randomize()
	_schedule()

func _schedule() -> void:
	wait_left = rng.randf_range(minimum_wait, maxf(minimum_wait, maximum_wait))

func begin_event() -> bool:
	if active_left > 0.0:
		return false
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
	var count: int = 5 if PERF.profile == PERF.Profile.LOW else 9
	for i in range(count):
		var angle: float = float(i) * TAU / float(count) + age * 0.35
		var radius: float = 44.0 + 8.0 * sin(age * 0.8 + float(i))
		var at: Vector2 = Vector2(cos(angle) * radius, sin(angle) * radius * 0.45 - 18.0 - age * 4.0)
		var pulse: float = (0.65 + 0.35 * sin(age * 2.0 + float(i))) * fade
		draw_circle(at, 6.0, Color(0.56, 0.43, 0.78, 0.12 * pulse))
		draw_circle(at, 2.1, Color(0.87, 0.77, 1.0, 0.85 * pulse))
