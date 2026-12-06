extends "res://scripts/carryable.gd"
## Bounded physical wildlife, separate from cheap decorative critters.
## Existing carry controls and collision arc remain the authority.
@export var animal_id: String = ""
@export var initially_trapped: bool = false
@export var recurring_rescue: bool = false
@export var recurring_town: bool = false
@export var rescue_sites: PackedVector2Array = PackedVector2Array()
var generation: int = -1
var chaos_bound: bool = false
const HARD_WALL_SPEED: float = 310.0
const HARD_GROUND_SPEED: float = 430.0
const SAFE_RELEASE_DISTANCE: float = 105.0
const PICKUP_REACH: float = 66.0
const ROAM_RADIUS: float = 68.0
const RULES = preload("res://scripts/world/chaos_rules.gd")
const HARE_MOTION = preload("res://scripts/world/hare_motion.gd")
const KEYS = preload("res://scripts/input/keybindings_v351.gd")
var inv: Node
var world: Node
var throw_actor: PhysicsBody2D
var trap_origin: Vector2
var rescue_pending: bool = false
var dead: bool = false
var gentle_release: bool = false
var failure_notified: bool = false
var rest_anchor: Vector2
var roam_clock: float = 0.0
var retreat_left: float = 0.0
var retreat_heading: Vector2 = Vector2.RIGHT
var visitor: Node2D
var hare_pose: int = HARE_MOTION.Pose.REST
var hare_phase: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("chaos_animal")
	trap_origin = global_position
	rescue_pending = initially_trapped
	interaction_name = "Hare"
	# These animals are not puzzle weights and do not produce crate FX.
	angular_damp = 8.0
	lock_rotation = true
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	freeze = true
	rest_anchor = global_position
	roam_clock = float(posmod(name.hash(), 997)) / 997.0 * TAU
	art.region_enabled = true
	art.region_filter_clip_enabled = true
	_sync_hare_texture()
	art.position.y = -HARE_MOTION.CENTER_Y
	hare_phase = fposmod(roam_clock, float(HARE_MOTION.FRAMES))
	_animate_hare(HARE_MOTION.Pose.ALERT if rescue_pending else HARE_MOTION.Pose.REST, 0.0)
	shadow.modulate.a = 0.25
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
		rest_anchor = global_position
		queue_redraw()
		return
	if recurring_town:
		if animal_id.is_empty() or not inv.town_hare_ready():
			_disappear()
			return
		generation = inv.chaos_town_cycle
		rescue_pending = false
		rest_anchor = global_position
		queue_redraw()
		return
	if animal_id.is_empty() or inv.has_collected(_death_key()):
		_disappear()
		return
	rescue_pending = initially_trapped and not inv.has_collected(_rescue_key())
	queue_redraw()

func can_pick_up() -> bool:
	return chaos_bound and not dead and not held and freeze and z_height <= 0.01 and thrown_timer <= 0.0

func pickup_reachable(distance: float) -> bool:
	return can_pick_up() and distance <= PICKUP_REACH

func prompt_text() -> String:
	var action: String = "FREE TRAPPED HARE" if rescue_pending and global_position.distance_to(trap_origin) < SAFE_RELEASE_DISTANCE else "PICK UP HARE"
	return KEYS.label("interact") + "  " + action

func carrying_prompt() -> String:
	var release: String = KEYS.label("drop") + "  RELEASE"
	if rescue_pending and is_instance_valid(world) and is_instance_valid(world.get_node_or_null("GhostGirl")):
		var actor: Node2D = world.get_node("GhostGirl")
		if actor.global_position.distance_to(trap_origin) < SAFE_RELEASE_DISTANCE:
			release = "CARRY AWAY FROM THE SNARE · " + release
	return release + "    " + KEYS.label("throw") + "  THROW"

# Sweep the real body shape, not just a ray through its center.
func safe_release_point(character: PhysicsBody2D, desired: Vector2) -> Vector2:
	if not held or not is_instance_valid(character):
		return Vector2.INF
	var origin: Vector2 = character.global_position
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = ($Shape as CollisionShape2D).shape
	query.collision_mask = original_collision_mask
	query.exclude = [get_rid(), character.get_rid()]
	query.margin = 1.0
	query.transform = Transform2D(0.0, origin)
	var space := get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return Vector2.INF
	query.motion = desired - origin
	var fractions: PackedFloat32Array = space.cast_motion(query)
	if fractions.size() < 2:
		return Vector2.INF
	var point: Vector2 = origin.lerp(desired, clampf(fractions[0] - 0.03, 0.0, 1.0))
	if point.distance_to(origin) < 18.0:
		return Vector2.INF
	query.motion = Vector2.ZERO
	query.transform = Transform2D(0.0, point)
	return point if space.intersect_shape(query, 1).is_empty() else Vector2.INF

func pick_up(attachment: Marker2D) -> void:
	if not can_pick_up():
		return
	gentle_release = false
	failure_notified = false
	throw_actor = null
	super.pick_up(attachment)
	art.position.y = -12.0
	_animate_hare(HARE_MOTION.Pose.CARRY, 0.0)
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
	if absf(direction.x) > 0.1:
		art.flip_h = direction.x < 0.0
	_animate_hare(HARE_MOTION.Pose.AIR, 0.0)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if dead:
		if retreat_left > 0.0:
			_advance_retreat(delta)
		return
	if not chaos_bound:
		return
	var before_height: float = z_height
	var falling_speed: float = maxf(0.0, 840.0 * delta - z_velocity)
	var was_thrown: bool = thrown_timer > 0.0
	super._physics_process(delta)
	if held:
		_animate_hare(HARE_MOTION.Pose.CARRY, delta)
		return
	art.position.y = -HARE_MOTION.CENTER_Y - z_height
	shadow.modulate.a *= 0.25
	if was_thrown and before_height > 0.0 and z_height <= 0.0 and falling_speed >= HARD_GROUND_SPEED:
		_hard_impact()
		if dead:
			return
	var settled: bool = z_height <= 0.01 and absf(z_velocity) <= 0.01 and linear_velocity.length() <= 5.0 and thrown_timer <= 0.0
	if not settled:
		_animate_hare(HARE_MOTION.Pose.AIR, delta)
		return
	if not freeze:
		freeze = true
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		rest_anchor = global_position
	if gentle_release:
		gentle_release = false
		if rescue_pending and RULES.rescue_is_clear(global_position.distance_to(trap_origin), z_height, z_velocity, linear_velocity.length()):
			if not _complete_rescue() and not failure_notified:
				failure_notified = true
				_notice("THE RESCUE COULD NOT BE SAVED · TRY AGAIN")
	if dead:
		return
	throw_actor = null
	if not rescue_pending:
		_advance_roam(delta)
	else:
		_animate_hare(HARE_MOTION.Pose.ALERT, delta)

# Switch presentation only; carrying, flight and rescue keep their real state.
func _sync_hare_texture() -> bool:
	var animated: bool = HARE_MOTION.valid_atlas(HARE_MOTION.TEXTURE)
	var texture: Texture2D = HARE_MOTION.TEXTURE if animated else HARE_MOTION.LEGACY
	if art.texture!=texture:
		art.texture=texture
	art.scale=Vector2.ONE*(HARE_MOTION.WORLD_SIZE/(HARE_MOTION.CELL if animated else 48.0))
	return animated

func _animate_hare(pose: int, delta: float, speed: float = 0.0) -> void:
	if pose != hare_pose:
		hare_pose = pose
		hare_phase = 0.0
	hare_phase = HARE_MOTION.next_phase(hare_phase, delta, hare_pose, speed)
	art.region_rect = HARE_MOTION.frame_region(hare_pose, floori(hare_phase)) if _sync_hare_texture() else HARE_MOTION.LEGACY_REGION

func _advance_roam(delta: float) -> void:
	if not is_instance_valid(visitor) and is_instance_valid(world):
		visitor = world.get_node_or_null("GhostGirl") as Node2D
	if not is_instance_valid(visitor):
		_animate_hare(HARE_MOTION.Pose.REST, delta)
		return
	roam_clock += delta
	var away: Vector2 = global_position - visitor.global_position
	var sneaking: bool = bool(visitor.get("sneaking_v351"))
	var alert: bool = away.length() < RULES.hare_alert_reach(sneaking)
	var target: Vector2 = rest_anchor
	var pace: float = 31.0
	if alert:
		if away.length_squared() < 0.01:
			away = Vector2.RIGHT
		target = rest_anchor + away.normalized() * ROAM_RADIUS
		pace = 145.0
	else:
		target += Vector2(sin(roam_clock * 0.65), cos(roam_clock * 0.43) * 0.55) * ROAM_RADIUS * 0.65
		if sin(roam_clock * 0.9) < -0.5:
			pace = 0.0
	_move_ground((target - global_position).limit_length(pace * delta), delta, alert)

func _move_ground(step: Vector2, delta: float, escaping: bool = false) -> void:
	var before: Vector2 = global_position
	if step.length_squared() >= 0.001:
		move_and_collide(step)
	var actual: Vector2 = global_position - before
	if absf(actual.x) > 0.01:
		art.flip_h = actual.x < 0.0
	var speed: float = actual.length() / maxf(delta, 0.00001)
	art.position.y = -HARE_MOTION.CENTER_Y
	_animate_hare(HARE_MOTION.ground_pose(speed, escaping, false, escaping), delta, speed)

func _advance_retreat(delta: float) -> void:
	retreat_left = maxf(0.0, retreat_left - delta)
	roam_clock += delta
	_move_ground(retreat_heading * 165.0 * delta, delta, true)
	modulate.a = smoothstep(0.0, 0.48, retreat_left)
	if retreat_left <= 0.0:
		queue_free()

func _complete_rescue() -> bool:
	if not rescue_pending or dead or not is_instance_valid(inv) or animal_id.is_empty() or not RULES.rescue_is_clear(global_position.distance_to(trap_origin), z_height, z_velocity, linear_velocity.length()):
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
	var committed: bool = false
	if recurring_rescue:
		committed = bool(inv.call("commit_road_hare_event", generation, step))
	elif recurring_town:
		committed = bool(inv.call("commit_town_hare_event", generation, step))
	else:
		committed = bool(inv.call("commit_chaos_act", _death_key(), step))
	if not committed:
		if not failure_notified:
			failure_notified = true
			_notice("THE EVENT COULD NOT BE SAVED")
		thrown_timer = 0.0
		return
	_disappear()

# A rescued hare escapes on the ground, then fades. Keep collision mask
# for its short retreat while removing interaction immediately.
func _retire_rescued() -> void:
	dead = true
	remove_from_group("interactable")
	remove_from_group("carryable")
	set_deferred("collision_layer", 0)
	freeze = true
	linear_velocity = Vector2.ZERO
	retreat_heading = (global_position - trap_origin).normalized()
	if retreat_heading.is_zero_approx():
		retreat_heading = Vector2.RIGHT
	retreat_left = 1.4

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
