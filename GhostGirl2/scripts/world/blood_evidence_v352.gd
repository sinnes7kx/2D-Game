extends Node2D
## Bounded per-corpse trails; decay without tracking a hidden player or body.
var heading: Vector2 = Vector2.RIGHT
var age: float = 0.0
var noticed: Dictionary = {}
var trail_id: int = -1
var sequence: int = 0
var washed: float = 0.0
func _ready() -> void:
	add_to_group("blood_evidence_v352")
	add_to_group("blood_cleanable_v354")
	z_index = -1
func _process(delta: float) -> void:
	var root: Node=get_tree().current_scene
	if root!=null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD")):
		return
	age += delta
	if age >= 160.0:
		queue_free()
	else:
		modulate.a = lerpf(0.9,0.12,clampf(age/160.0,0.0,1.0)) * (1.0 - washed)
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, heading.angle(), Vector2(1.0,0.38))
	draw_circle(Vector2.ZERO, 12.0, Color("592835"))
	draw_circle(Vector2(-9,6), 5.0, Color("4a2530"))
	draw_circle(Vector2(12,-5), 3.0, Color("652d38"))

func clean_v354() -> void:
	remove_from_group("blood_evidence_v352")
	remove_from_group("blood_cleanable_v354")
	hide()
	queue_free()


func wash_blood(fraction: float) -> void:
	washed = minf(1.0, washed + fraction)
	if is_equal_approx(washed, 1.0):
		clean_v354()
