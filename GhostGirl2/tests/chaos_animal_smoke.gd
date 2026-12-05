extends SceneTree
const RULES = preload("res://scripts/world/chaos_rules.gd")
const HARE = preload("res://scenes/chaos_hare.tscn")
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")
const ROAD = preload("res://scenes/rooms/westwood_road.tscn")
const MARK = preload("res://scripts/ui/chaos_indicator.gd")

class TestInventory extends "res://scripts/inventory.gd":
	var allow_commit: bool = true
	var writes: int = 0
	func _commit_inventory_edit() -> bool:
		writes += 1
		return allow_commit

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	assert(RULES.restored(null) == 0)
	assert(RULES.restored(-80) == -50 and RULES.restored(85.0) == 50)
	assert(RULES.next_value(50,1) == 50 and RULES.next_value(-50,-1) == -50)
	assert(RULES.visible_tier(29) == 0 and RULES.visible_tier(30) == 1)
	assert(RULES.visible_tier(-30) == 0 and RULES.visible_tier(-31) == 1)
	assert(RULES.visible_tier(50) == 3 and RULES.visible_tier(-50) == 3)
	assert(RULES.witness_sector(Vector2.ZERO,Vector2.RIGHT,Vector2(100,0)))
	assert(not RULES.witness_sector(Vector2.ZERO,Vector2.RIGHT,Vector2(-100,0)))
	var inv := TestInventory.new()
	var indicator := MARK.new()
	root.add_child(indicator)
	indicator.bind_inventory(inv)
	assert(inv.commit_chaos_act("chaos:test:aid",-1) and inv.chaos == -1)
	assert(indicator.change == -1 and indicator.current == -1)
	assert(not inv.commit_chaos_act("chaos:test:aid",-1))
	inv.allow_commit = false
	assert(not inv.commit_chaos_act("chaos:test:bad",1))
	assert(inv.chaos == -1 and not inv.has_collected("chaos:test:bad"))
	inv.allow_commit = true
	var saved: Dictionary = inv._build_save_data()
	var restored := TestInventory.new()
	assert(restored._restore_save_data(saved))
	assert(restored.chaos == -1 and restored.has_collected("chaos:test:aid"))
	saved.erase("chaos")
	assert(restored._restore_save_data(saved) and restored.chaos == 0)
	restored.free()
	var town := TOWN.instantiate()
	var road := ROAD.instantiate()
	assert(town.has_node("Gameplay/TownPhysicalHare"))
	assert(road.get_node("Gameplay/TrappedHare").initially_trapped)
	town.free()
	road.free()
	var host := Node2D.new()
	root.add_child(host)
	var hare := HARE.instantiate()
	hare.animal_id = "fixture_hare"
	hare.initially_trapped = true
	host.add_child(hare)
	hare.bind_chaos(inv,host)
	assert(hare.is_in_group("carryable") and hare.rescue_pending)
	var actor := CharacterBody2D.new()
	actor.add_to_group("ghost_girl_player")
	host.add_child(actor)
	var hand := Marker2D.new()
	actor.add_child(hand)
	hare.pick_up(hand)
	assert(hare.held and hare.get_parent() == hand)
	hare.release_to(host,Vector2(140,0),Vector2.RIGHT,false,actor)
	assert(not hare.held and hare.gentle_release)
	# Test actual landing through the existing vertical arc, not direct flag grants.
	for i in range(90):
		await physics_frame
		if not hare.rescue_pending:
			break
	assert(not hare.rescue_pending and inv.chaos == -2)
	assert(inv.has_collected("chaos:animal_rescue:fixture_hare"))
	assert(not hare._complete_rescue())
	hare.pick_up(hand)
	hare.release_to(host,Vector2(140,0),Vector2.RIGHT,true,actor)
	assert(hare.thrown_timer > 0.0)
	# Direct confirmed impact handler fixture; full physical wall contact
	# and resident occlusion require the live room acceptance pass.
	hare._hard_impact()
	assert(hare.dead and inv.chaos == -2)
	assert(inv.has_collected("chaos:animal_death:fixture_hare"))
	host.free()
	indicator.free()
	inv.free()
	print("PASS: Chaos policy, atomic saves, rollback, authored animals and rescue landing")
	quit(0)
