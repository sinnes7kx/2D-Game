extends Node2D
## Presentation only; no simulated crafting, inventory grants, combat or UI.
const PERF = preload("res://scripts/performance_profiles_v230.gd")
@export_enum("ledger", "forge", "fletcher", "relic") var kind: String = "ledger"
@export var resident_path: NodePath
@export var work_stop: int = 0
var resident: Node
var clock: float = 0.0
var pending: float = 0.0
var active: bool = false

func _ready() -> void:
	resident = get_node_or_null(resident_path)

func _process(delta: float) -> void:
	var working: bool = is_instance_valid(resident) and bool(resident.call("is_working_at_stop", work_stop))
	if working != active:
		active = working
		clock = 0.0
		pending = 0.0
		queue_redraw()
	if not active:
		return
	clock += delta
	pending += delta
	var hz: float = PERF.ambient_hz()
	if PERF.due(pending, hz):
		pending = PERF.remainder(pending, hz)
		queue_redraw()

func _draw() -> void:
	if not active:
		return
	match kind:
		"forge":
			# Brief embers from the anvil, not combat particles.
			var beat: float = fposmod(clock, 2.5)
			if beat < 0.48:
				var age: float = beat / 0.48
				for i in range(5):
					var angle: float = -PI * (0.18 + float(i) * 0.16)
					var at: Vector2 = Vector2(0, -55) + Vector2(cos(angle), sin(angle)) * (5.0 + age * 29.0) + Vector2(0, age * age * 8.0)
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
