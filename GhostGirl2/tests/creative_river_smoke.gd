extends SceneTree
const RIVER = preload("res://scripts/world/creative_river_crossing.gd")
const SERAPH = preload("res://scripts/seraph_descent_v292.gd")
class FakeInventory extends Node:
	var flags: Dictionary = {}
	var writable: bool = true
	func has_collected(key: String) -> bool:
		return flags.has(key)
	func commit_discovery(key: String) -> bool:
		if not writable:
			return false
		flags[key] = true
		return true

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	assert(RIVER.spans_banks(Vector2(1118,900),Vector2(1368,900)))
	assert(not RIVER.spans_banks(Vector2(1118,900),Vector2(1260,900)))
	assert(not RIVER.spans_banks(Vector2(1118,900),Vector2(1368,1020)))
	var travel: float = 0.0
	for i in range(1,ceili(SERAPH.DURATION*60.0)+1):
		travel += SERAPH.speed_at(minf(float(i)/60.0,SERAPH.DURATION))/60.0
	assert(travel > RIVER.EAST-RIVER.WEST+2.0*RIVER.FOOT_MARGIN)
	var packed: PackedScene = load("res://scenes/rooms/alderfall_brook.tscn") as PackedScene
	var room: Node2D = packed.instantiate() as Node2D
	root.add_child(room)
	var inv: FakeInventory = FakeInventory.new()
	root.add_child(inv)
	var river: Node2D = room.get_node("Gameplay/CreativeRiver") as Node2D
	river.call("bind_inventory",inv)
	assert(river.call("unsafe_landing",Vector2(1236,900)))
	assert(not river.call("unsafe_landing",Vector2(1180,900)))
	assert(not river.call("unsafe_landing",Vector2(1292,900)))
	var actor: CharacterBody2D = CharacterBody2D.new()
	actor.collision_layer = 0
	actor.collision_mask = 2 | 64
	var feet: CollisionShape2D = CollisionShape2D.new()
	var hull: CapsuleShape2D = CapsuleShape2D.new()
	hull.radius = 15.0
	hull.height = 36.0
	feet.shape = hull
	feet.position = Vector2(0,-14)
	actor.add_child(feet)
	root.add_child(actor)
	actor.global_position = Vector2(1180,900)
	await physics_frame
	# A physical movement query against the real room geometry, with the
	# same feet and collision bits as Ghost Girl's river traversal.
	var stopped: KinematicCollision2D = actor.move_and_collide(Vector2(124,0),true)
	assert(stopped != null)
	actor.collision_mask = 2
	assert(actor.move_and_collide(Vector2(124,0),true) == null)
	actor.collision_mask = 2 | 64
	actor.global_position = Vector2(1236,900)
	river.call("finish_airborne",actor,Vector2(1180,900))
	assert(actor.global_position == Vector2(1180,900))
	actor.global_position = Vector2(1300,900)
	river.call("finish_airborne",actor,Vector2(1180,900))
	assert(inv.has_collected(RIVER.AIR_KEY))
	assert(str(river.get("method")).is_empty())
	inv.writable = false
	river.call("recover_rope")
	assert(not inv.has_collected(RIVER.ROPE_KEY))
	inv.writable = true
	river.call("recover_rope")
	assert(inv.has_collected(RIVER.ROPE_KEY))
	inv.writable = false
	river.call("ask_carpenter")
	assert(str(river.get("method")).is_empty())
	inv.writable = true
	river.call("ask_carpenter")
	assert(inv.has_collected(RIVER.CARPENTER_KEY))
	assert(not river.call("unsafe_landing",Vector2(1236,900)))
	assert(river.call("unsafe_landing",Vector2(1236,830)))
	await process_frame
	assert((river.get_node("CrossingBarrier/Shape") as CollisionShape2D).disabled)
	actor.global_position = Vector2(1180,900)
	await physics_frame
	assert(actor.move_and_collide(Vector2(124,0),true) == null)
	actor.global_position = Vector2(1180,810)
	await physics_frame
	assert(actor.move_and_collide(Vector2(124,0),true) != null)
	room.free()
	room = packed.instantiate() as Node2D
	root.add_child(room)
	river = room.get_node("Gameplay/CreativeRiver") as Node2D
	river.call("bind_inventory",inv)
	assert(str(river.get("method"))=="carpenter")
	inv.flags.clear()
	river.call("bind_inventory",inv)
	var tree: StaticBody2D = river.get_node("BridgeTree") as StaticBody2D
	tree.set("fall_direction",Vector2.DOWN)
	tree.set("landing_length",250.0)
	river.call("_tree_landed",tree)
	assert(not inv.has_collected(RIVER.TREE_KEY))
	tree.set("fall_direction",Vector2.RIGHT)
	tree.set("landing_length",250.0)
	inv.writable = false
	river.call("_tree_landed",tree)
	assert(not inv.has_collected(RIVER.TREE_KEY))
	await process_frame
	inv.writable = true
	tree.set("fall_direction",Vector2.RIGHT)
	tree.set("landing_length",250.0)
	river.call("_tree_landed",tree)
	assert(inv.has_collected(RIVER.TREE_KEY))
	assert(str(river.get("method"))=="tree")
	assert(not river.call("unsafe_landing",Vector2(1236,900)))
	await process_frame
	assert((river.get_node("CrossingBarrier/Shape") as CollisionShape2D).disabled)
	assert(tree.collision_layer==0)
	room.free()
	room = packed.instantiate() as Node2D
	root.add_child(room)
	river = room.get_node("Gameplay/CreativeRiver") as Node2D
	river.call("bind_inventory",inv)
	assert(str(river.get("method"))=="tree")
	await process_frame
	assert((river.get_node("CrossingBarrier/Shape") as CollisionShape2D).disabled)
	assert(bool(river.get_node("BridgeTree").get("broken")))
	room.free()
	actor.free()
	inv.free()
	print("PASS: creative crossing geometry, actual skill range, recovery, both persistent methods and rejected writes")
	quit(0)
