extends "res://scripts/carryable.gd"
## Bounded physical wildlife, separate from cheap decorative critters.
## Existing carry controls and collision arc remain the authority.
@export var animal_id: String = ""
@export var initially_trapped: bool = false
@export var recurring_rescue: bool = false
@export var rescue_sites: PackedVector2Array = PackedVector2Array()
var generation: int = -1
var chaos_bound: bool = false
const HARD_WALL_SPEED: float = 310.0
const HARD_GROUND_SPEED: float = 430.0
const SAFE_RELEASE_DISTANCE: float = 105.0
var inv: Node
var world: Node
var throw_actor: PhysicsBody2D
var trap_origin: Vector2
var rescue_pending: bool = false
var dead: bool = false
var gentle_release: bool = false
var failure_notified: bool = false

func _ready() -> void:
	super._ready()
	add_to_group("chaos_animal")
	trap_origin = global_position
	rescue_pending = initially_trapped
	interaction_name = "Hare"
	# These animals are not puzzle weights and do not produce crate FX.
	angular_damp = 8.0
	freeze = true
	queue_redraw()

func _death_key() -> String:
	return "chaos:animal_death:" + animal_id

func _rescue_key() -> String:
	return "chaos:animal_rescue:" + animal_id

func bind_chaos(inventory: Node, game: Node) -> void:
	if chaos_bound:
		return
	chaos_bound = true
	inv = inventory
	world = game
	if recurring_rescue:
		if animal_id.is_empty() or not inv.road_hare_ready():
			_disappear()
			return
		generation = inv.chaos_road_cycle
		if not rescue_sites.is_empty():
			position = rescue_sites[posmod(generation, rescue_sites.size())]
			trap_origin = global_position
		rescue_pending = true
		queue_redraw()
		return
	if animal_id.is_empty() or inv.has_collected(_death_key()):
		_disappear()
		return
	rescue_pending = initially_trapped and not inv.has_collected(_rescue_key())
	queue_redraw()

func prompt_text() -> String:
	return "E  FREE THE TRAPPED HARE" if rescue_pending and freeze and global_position.distance_to(trap_origin) < SAFE_RELEASE_DISTANCE else "E  PICK UP HARE"

func pick_up(attachment: Marker2D) -> void:
	if dead or held:
		return
	gentle_release = false
	failure_notified = false
	throw_actor = null
	super.pick_up(attachment)
	queue_redraw()

func release_to(parent_node: Node2D, world_position: Vector2, direction: Vector2, should_throw: bool, character: PhysicsBody2D) -> void:
	if dead or not held:
		return
	throw_actor = character if should_throw else null
	gentle_release = not should_throw
	super.release_to(parent_node, world_position, direction, should_throw, character)
	# Keep animals upright; the parent crate's random spin is not appropriate.
	angular_velocity = 0.0
	rotation = 0.0
	queue_redraw()

func _physics_process(delta: float) -> void:
	if dead:
		return
	var before_height: float = z_height
	var falling_speed: float = absf(z_velocity - 840.0 * delta)
	var was_thrown: bool = thrown_timer > 0.0
	super._physics_process(delta)
	if held:
		return
	if was_thrown and before_height > 0.0 and z_height <= 0.0 and falling_speed >= HARD_GROUND_SPEED:
		_hard_impact()
		return
	if gentle_release and z_height <= 0.0 and rescue_pending and global_position.distance_to(trap_origin) >= SAFE_RELEASE_DISTANCE:
		gentle_release = false
		if not _complete_rescue() and not failure_notified:
			failure_notified = true
			_notice("THE RESCUE COULD NOT BE SAVED · TRY AGAIN")
	if z_height <= 0.0 and thrown_timer <= 0.0 and linear_velocity.length() < 5.0:
		freeze = true
		gentle_release = false
		throw_actor = null

func _complete_rescue() -> bool:
	if not rescue_pending or dead or not is_instance_valid(inv) or animal_id.is_empty():
		return false
	var committed: bool = bool(inv.call("commit_road_hare_event", generation, -1)) if recurring_rescue else bool(inv.call("commit_chaos_act", _rescue_key(), -1))
	if not committed:
		return false
	rescue_pending = false
	failure_notified = false
	# Successful morality feedback comes only from the HUD icon.
	queue_redraw()
	if recurring_rescue:
		_retire_rescued()
	return true

func _on_body_impact(other: Node) -> void:
	if dead or held or thrown_timer <= 0.0 or not is_instance_valid(other):
		return
	var impact_speed: float = maxf(v201_previous_thrown_speed, linear_velocity.length())
	if impact_speed >= HARD_WALL_SPEED:
		_hard_impact()

func _spawn_impact() -> void:
	# Do not play crate shards or crate-specific effects on wildlife.
	pass

func _hard_impact() -> void:
	if dead or not is_instance_valid(throw_actor) or not throw_actor.is_in_group("ghost_girl_player") or not is_instance_valid(inv) or animal_id.is_empty():
		return
	var witnessed: bool = false
	if is_instance_valid(world):
		var active_room: Node = world.get_node_or_null("Room")
		for resident: Node in get_tree().get_nodes_in_group("town_resident_v317"):
			if is_instance_valid(active_room) and not active_room.is_ancestor_of(resident):
				continue
			if resident.has_method("witnesses_chaos") and bool(resident.call("witnesses_chaos", global_position, throw_actor)):
				witnessed = true
				break
	var step: int = 1 if witnessed else 0
	var committed: bool = bool(inv.call("commit_road_hare_event", generation, step)) if recurring_rescue else bool(inv.call("commit_chaos_act", _death_key(), step))
	if not committed:
		if not failure_notified:
			failure_notified = true
			_notice("THE EVENT COULD NOT BE SAVED")
		thrown_timer = 0.0
		return
	_disappear()

# A completed recurring encounter retires the released animal, rather than
# letting a player pick it up again and claim another event on the same actor.
func _retire_rescued() -> void:
	dead = true
	remove_from_group("interactable")
	remove_from_group("carryable")
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.9)
	fade.finished.connect(queue_free)

func _disappear() -> void:
	dead = true
	remove_from_group("interactable")
	remove_from_group("carryable")
	hide()
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	queue_free()

func _notice(message: String) -> void:
	if is_instance_valid(world):
		var hud: Node = world.get_node_or_null("HUD")
		if is_instance_valid(hud):
			hud.call("show_pickup", message, Color("e1d2b6"))

func _draw() -> void:
	# Small snare ring, only while the animal remains in its original trap.
	if rescue_pending and not held and global_position.distance_to(trap_origin) < 25.0:
		draw_arc(Vector2(0, 2), 19.0, 0.0, TAU, 28, Color("93816b"), 2.0, true)
		draw_line(Vector2(15,9),Vector2(28,16),Color("93816b"),2.0,true)
