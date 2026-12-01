@tool
extends Node2D
## A persistent weighted rose seal, independently editable per room.
## Pull the linked real crate with Q or carry it with E and drop it with G.
## The coffer and collision gate unlock only once the crate rests on the plate.
@export var crate_path: NodePath
## Opt-in systemic plates accept any settled room-owned carryable.
@export var accept_any_weight: bool = false
@export var settle_seconds: float = 0.35
var occupied_seconds: float = 0.0
var retry_left: float = 0.0
@export var gate_path: NodePath
@export var discovery_id: String = ""
@export_range(25.0, 90.0, 1.0) var trigger_radius: float = 48.0
var activated: bool = false
var occupied: bool = false
var glow_time: float = 0.0
var save_inventory: Node

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("rose_weight_plate")

func restore_secret(inventory: Node) -> void:
	save_inventory = inventory
	occupied_seconds = 0.0
	retry_left = 0.0
	if inventory != null and not discovery_id.is_empty():
		activated = bool(inventory.call("has_collected", discovery_id))
	_apply_gate()

func _apply_gate() -> void:
	var gate: Node = get_node_or_null(gate_path)
	if gate != null and gate.has_method("set_open"):
		gate.call("set_open", activated)

# The weight is determined from actual physical state, never an item name.
func weight_is_valid(crate: RigidBody2D) -> bool:
	if not is_instance_valid(crate) or crate.is_queued_for_deletion() or bool(crate.get("held")):
		return false
	if not crate.is_in_group("carryable") or float(crate.get("z_height")) >= 13.0:
		return false
	if crate.global_position.distance_to(global_position) > trigger_radius:
		return false
	if accept_any_weight and (crate.linear_velocity.length() > 25.0 or absf(float(crate.get("z_velocity"))) > 20.0):
		return false
	return true

func _has_weight() -> bool:
	if not accept_any_weight:
		return weight_is_valid(get_node_or_null(crate_path) as RigidBody2D)
	var gameplay: Node = get_parent().get_parent()
	for item in get_tree().get_nodes_in_group("carryable"):
		if item is RigidBody2D and (gameplay.is_ancestor_of(item) or int(item.get_meta("creative_weight_room",0)) == gameplay.get_instance_id()) and weight_is_valid(item):
			return true
	return false

func _record_activation() -> bool:
	if discovery_id.is_empty():
		return true
	if not is_instance_valid(save_inventory):
		return false
	if save_inventory.has_method("commit_discovery"):
		return bool(save_inventory.call("commit_discovery", discovery_id))
	# Existing fixture/legacy inventory contract, with rollback.
	var flags: Dictionary = save_inventory.get("collected_pickups")
	var existed: bool = flags.has(discovery_id)
	flags[discovery_id] = true
	if bool(save_inventory.call("save_game")):
		return true
	if not existed:
		flags.erase(discovery_id)
	return false

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or activated:
		return
	retry_left = maxf(0.0, retry_left - delta)
	occupied = _has_weight()
	occupied_seconds = occupied_seconds + delta if occupied else 0.0
	if not occupied or retry_left > 0.0 or (accept_any_weight and occupied_seconds < settle_seconds):
		return
	if not _record_activation():
		retry_left = 1.0
		occupied_seconds = 0.0
		return
	activated = true
	_apply_gate()
	var main: Node = get_tree().current_scene
	if main != null and main.has_node("HUD"):
		main.get_node("HUD").call("show_pickup", "INGENUITY · THE WEIGHT AWAKENS A ROSE SEAL" if accept_any_weight else "THE WEIGHT AWAKENS A ROSE SEAL")
	queue_redraw()

func _process(delta: float) -> void:
	glow_time += delta
	queue_redraw()

func _draw() -> void:
	var bright: Color = Color(0.88, 0.68, 0.92, 0.95) if activated else Color(0.62, 0.46, 0.72, 0.78)
	var flicker: float = 0.12 * sin(glow_time * 2.6)
	draw_circle(Vector2.ZERO, trigger_radius + 7.0, Color(0.38, 0.19, 0.48, 0.11 + flicker * 0.3))
	draw_arc(Vector2.ZERO, trigger_radius, 0.0, TAU, 44, bright, 4.0, true)
	draw_arc(Vector2.ZERO, trigger_radius - 12.0, 0.0, TAU, 44, Color(bright.r, bright.g, bright.b, 0.55), 1.8, true)
	for i in range(8):
		var a: float = float(i) * TAU / 8.0
		draw_circle(Vector2.from_angle(a) * (trigger_radius - 5.0), 2.5, bright)
	draw_circle(Vector2.ZERO, 11.0 if activated else 7.0, bright)
	if activated:
		draw_arc(Vector2.ZERO, trigger_radius + 15.0, 0.0, TAU, 48, Color(0.86, 0.71, 0.99, 0.34), 2.0)
