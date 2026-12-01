extends SceneTree
const GAME = preload("res://scripts/game.gd")
class FixtureInventory extends Node:
	var collected_pickups: Dictionary = {}
	var writable: bool = true
	func has_collected(key: String) -> bool:
		return collected_pickups.has(key)
	func save_game() -> bool:
		return writable
	func commit_discovery(key: String) -> bool:
		if not writable:
			return false
		collected_pickups[key] = true
		return true

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var inv: FixtureInventory = FixtureInventory.new()
	root.add_child(inv)
	var packed: PackedScene = load(GAME.ROOMS["briarbound_sanctuary"]) as PackedScene
	var room: Node2D = packed.instantiate() as Node2D
	root.add_child(room)
	var plate: Node2D = room.get_node("Gameplay/Plates/WeightSeal")
	var gate: StaticBody2D = room.get_node("Gameplay/Seals/WeightedDoor")
	var root_gate: StaticBody2D = room.get_node("Gameplay/Seals/RootDoor")
	var rock: StaticBody2D = room.get_node("Gameplay/V201WorldPuzzles/CollapsedArch")
	var knot: Node2D = room.get_node("Gameplay/V202WorldPuzzles/RootKnot")
	plate.call("restore_secret", inv)
	rock.call("restore_from_inventory", inv)
	knot.call("restore_from_inventory", inv)
	# Test actual authored collision with the player's capsule.
	var actor: CharacterBody2D = CharacterBody2D.new()
	actor.collision_layer = 0
	actor.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var hull: CapsuleShape2D = CapsuleShape2D.new()
	hull.radius = 15.0
	hull.height = 36.0
	shape.shape = hull
	shape.position = Vector2(0,-14)
	actor.add_child(shape)
	root.add_child(actor)
	for x in [800.0,1600.0,2400.0]:
		actor.global_position = Vector2(x,1370)
		await physics_frame
		assert(actor.move_and_collide(Vector2(0,-410),true) != null)
	# Any of the three real crates can count, but not while held or airborne.
	var crate: RigidBody2D = room.get_node("Gameplay/Carryables/OfferingCrate")
	crate.freeze = true
	crate.set_meta("creative_weight_room", room.get_node("Gameplay").get_instance_id())
	# Gameplay drops reparent the carried object to the game root.
	crate.reparent(root,true)
	crate.global_position = plate.global_position
	crate.set("held",true)
	assert(not plate.call("weight_is_valid",crate))
	crate.set("held",false)
	crate.set("z_height",50.0)
	assert(not plate.call("weight_is_valid",crate))
	crate.set("z_height",0.0)
	crate.linear_velocity = Vector2(70,0)
	assert(not plate.call("weight_is_valid",crate))
	crate.linear_velocity = Vector2.ZERO
	assert(plate.call("weight_is_valid",crate))
	crate.set_meta("creative_weight_room",0)
	assert(not plate.call("_has_weight"))
	crate.set_meta("creative_weight_room",room.get_node("Gameplay").get_instance_id())
	assert(plate.call("_has_weight"))
	inv.writable = false
	plate.call("_physics_process",0.4)
	assert(not bool(gate.get("open")) and not inv.has_collected("briarbound_weight_door"))
	inv.writable = true
	plate.call("_physics_process",1.1)
	assert(bool(gate.get("open")) and inv.has_collected("briarbound_weight_door"))
	# Different route, actual existing elemental and impact handlers.
	inv.writable = false
	assert(bool(rock.call("on_moonfall")))
	rock.call("receive_thrown_impact",220.0,Vector2(1600,1500))
	assert(not bool(rock.get("opened")))
	inv.writable = true
	rock.call("receive_thrown_impact",220.0,Vector2(1600,1500))
	assert(bool(rock.get("opened")) and inv.has_collected("briarbound_collapsed_arch_frost_crate"))
	inv.writable = false
	assert(not bool(knot.call("on_elemental_arrow_hit",1,0,false,false)))
	assert(not bool(root_gate.get("open")))
	inv.writable = true
	assert(bool(knot.call("on_elemental_arrow_hit",1,0,false,false)))
	assert(bool(root_gate.get("open")))
	await process_frame
	for x in [800.0,1600.0,2400.0]:
		actor.global_position = Vector2(x,1370)
		await physics_frame
		assert(actor.move_and_collide(Vector2(0,-410),true) == null)
	crate.free()
	room.free()
	room = packed.instantiate() as Node2D
	root.add_child(room)
	room.get_node("Gameplay/Plates/WeightSeal").call("restore_secret",inv)
	room.get_node("Gameplay/V201WorldPuzzles/CollapsedArch").call("restore_from_inventory",inv)
	room.get_node("Gameplay/V202WorldPuzzles/RootKnot").call("restore_from_inventory",inv)
	assert(bool(room.get_node("Gameplay/Seals/WeightedDoor").get("open")))
	assert(bool(room.get_node("Gameplay/Seals/RootDoor").get("open")))
	assert(bool(room.get_node("Gameplay/V201WorldPuzzles/CollapsedArch").get("opened")))
	assert(room.get_node("Gameplay/TreasureChests").get_child_count() == 1)
	room.free()
	actor.free()
	for pair in [["briar_hollow","briarbound_sanctuary"],["briarbound_sanctuary","silent_sacristy"],["silent_sacristy","reliquary_path"]]:
		for edge in [pair,[pair[1],pair[0]]]:
			var p: PackedScene = load(GAME.ROOMS[edge[0]]) as PackedScene
			var view: Node2D = p.instantiate() as Node2D
			assert(view.has_node("Gameplay/Portals/"+str(edge[1])))
			assert(view.has_node("SpawnPoints/From_"+str(edge[1])))
			view.free()
	inv.free()
	print("PASS: interchangeable weights, three independent physical routes, save rejection, restore and reciprocal exits")
	quit(0)
