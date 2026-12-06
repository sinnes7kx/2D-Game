extends RefCounted
## Neutral actors share player damage queries, not hostile AI/encounter groups.
const GROUP: String = "neutral_damage_targets"

static func install(actor: Node2D, radius: float, height: float) -> Area2D:
	var hurtbox := Area2D.new()
	hurtbox.name = "NeutralHurtbox"
	hurtbox.collision_layer = 32
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.position = Vector2(0,-height)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	hurtbox.add_child(shape)
	actor.add_child(hurtbox)
	actor.add_to_group(GROUP)
	return hurtbox

static func is_target(actor: Variant) -> bool:
	return is_instance_valid(actor) and actor is Node2D and not actor.is_queued_for_deletion() and actor.has_method("hit") and (actor.is_in_group("enemies") or (actor.is_in_group(GROUP) and actor.is_visible_in_tree()))

static func targets(tree: SceneTree) -> Array[Node]:
	var result: Array[Node] = tree.get_nodes_in_group("enemies")
	for actor in tree.get_nodes_in_group(GROUP):
		if is_target(actor) and not actor.is_in_group("enemies"):
			result.append(actor)
	return result

static func exclude_target(ray: PhysicsRayQueryParameters2D, target: Node) -> void:
	# A town resident's existing world-solid body is not a wall between
	# the player and that resident. All other obstacles remain solid.
	if target.is_in_group(GROUP) and target is CollisionObject2D:
		var ignored: Array[RID] = ray.exclude
		ignored.append(target.get_rid())
		ray.exclude = ignored

static func damage(actor: Node2D, health: float, amount: float) -> float:
	if not is_target(actor) or health<=0.0 or not is_finite(amount) or amount<=0.0:
		return health
	return maxf(0.0,health-amount)

static func die(actor: Node2D, hurtbox: Area2D) -> void:
	actor.remove_from_group(GROUP)
	actor.set_process(false)
	actor.set_physics_process(false)
	if is_instance_valid(hurtbox):
		hurtbox.set_deferred("collision_layer",0)
	if actor is CollisionObject2D:
		actor.set_deferred("collision_layer",0)
		actor.set_deferred("collision_mask",0)
	# Inert node stays in the room so authored NodePaths remain valid.
	# Normal room reload recreates it; no save, encounter or loot side effects.
	var fade: Tween = actor.create_tween()
	fade.tween_property(actor,"modulate:a",0.0,0.42)
	fade.tween_callback(actor.hide)
