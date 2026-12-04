@tool
extends Node2D

@export var interaction_name: String = "Garden gate"
@export var destination: String = "garden"
@export var opened: bool = false
@export var test_only_v364: bool = false
enum StairDirection { NONE, ASCEND, DESCEND }
@export var stair_direction: StairDirection = StairDirection.NONE
const CATACOMB_TEST_ROOMS_V364: Array[String] = ["catacomb_ashen_entry", "catacomb_ashen_ossuary", "catacomb_ashen_cistern", "catacomb_ashen_watch", "catacomb_ashen_sanctum"]
@export var draw_portal_effect: bool = true:
	set(value):
		draw_portal_effect = value
		set_process(value)
		queue_redraw()
var pulse: float = 0.0

func _ready() -> void:
	if test_only_v364 and not Engine.is_editor_hint() and not OS.is_debug_build():
		hide()
		set_process(false)
		return
	set_process(draw_portal_effect)
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("room_portal")

func _process(delta: float) -> void:
	pulse += delta
	queue_redraw()

func _draw() -> void:
	if not draw_portal_effect:
		return
	var c := Color(0.80, 0.66, 1.0, 0.95) if opened else Color(0.56, 0.42, 0.70, 0.82)
	var alpha := 0.35 + sin(pulse * 2.7) * 0.15
	draw_arc(Vector2(0, -16), 48.0, PI, TAU, 32, Color(c.r, c.g, c.b, alpha), 5.0, true)
	draw_line(Vector2(-48, -16), Vector2(-48, 19), c, 4.0, true)
	draw_line(Vector2(48, -16), Vector2(48, 19), c, 4.0, true)
	if not opened:
		for i in range(5):
			var x := float(i - 2) * 17.0
			draw_line(Vector2(x, -48), Vector2(x, 18), Color(0.70, 0.57, 0.88, alpha), 2.0, true)
	else:
		for j in range(9):
			var a: float = pulse * 0.5 + float(j) * TAU / 9.0
			var p := Vector2(cos(a) * 27.0, -18.0 + sin(a) * 14.0)
			draw_circle(p, 2.2, Color(0.98, 0.87, 1.0, 0.75))

# Direct tester links are deliberately separate from progression gates.
static func is_catacomb_test_link_v364(source: String, target: String) -> bool:
	return (source=="lanternhaven" and target in CATACOMB_TEST_ROOMS_V364) or (target=="lanternhaven" and source in CATACOMB_TEST_ROOMS_V364)
