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
	assert(RULES.town_entry("westwood_road","lanternhaven",9) == RULES.TownEntry.ALLOW)
	assert(RULES.town_entry("westwood_road","lanternhaven",10) == RULES.TownEntry.WARN)
	assert(RULES.town_entry("westwood_road","lanternhaven",29) == RULES.TownEntry.WARN)
	assert(RULES.town_entry("westwood_road","lanternhaven",30) == RULES.TownEntry.REFUSE)
	assert(RULES.town_entry("moonwake_crypt","lanternhaven",50) == RULES.TownEntry.REFUSE)
	assert(RULES.town_entry("lanternhaven","westwood_road",50) == RULES.TownEntry.ALLOW)
	assert(RULES.town_entry("lanternhaven_east_house","lanternhaven",50) == RULES.TownEntry.ALLOW)
	assert(RULES.town_entry("westwood_road","moonthorn_woods",50) == RULES.TownEntry.ALLOW)
	assert(RULES.town_entry("westwood_road","lanternhaven",-50) == RULES.TownEntry.ALLOW)
	assert(RULES.witness_sector(Vector2.ZERO,Vector2.RIGHT,Vector2(100,0)))
	assert(not RULES.witness_sector(Vector2.ZERO,Vector2.RIGHT,Vector2(-100,0)))
	var inv := TestInventory.new()
	var indicator := MARK.new()
	root.add_child(indicator)
	indicator.bind_inventory(inv)
	assert(inv.commit_chaos_act("chaos:test:aid",-1) and inv.chaos == -1)
	assert(indicator.change == -1 and indicator.current == -1)
	assert(indicator.change == -1)
	assert(is_equal_approx(indicator.flash_strength(), 1.0))
	assert(is_equal_approx(indicator.popup_alpha(), 1.0))
	indicator._process(0.2)
	assert(is_zero_approx(indicator.flash_strength()))
	assert(indicator.popup_alpha() > 0.85)
	var early_alpha: float = indicator.popup_alpha()
	indicator._process(0.5)
	assert(indicator.popup_alpha() < early_alpha and indicator.popup_alpha() > 0.0)
	assert(not inv.commit_chaos_act("chaos:test:aid",-1))
	inv.allow_commit = false
	assert(not inv.commit_chaos_act("chaos:test:bad",1))
	assert(inv.chaos == -1 and not inv.has_collected("chaos:test:bad"))
	assert(indicator.change == -1)
	indicator._process(MARK.DURATION)
	assert(indicator.popup_alpha() == 0.0 and indicator.change == 0)
	assert(not indicator.is_processing())
	inv.allow_commit = true
	assert(inv.commit_chaos_act("chaos:test:evil_feedback",1))
	assert(indicator.change == 1 and indicator.current == 0)
	indicator._process(0.2)
	assert(indicator.popup_alpha() > 0.85)
	indicator._process(MARK.DURATION)
	assert(inv.commit_chaos_act("chaos:test:neutral_feedback",0))
	assert(indicator.change == 0 and not indicator.is_processing())
	assert(inv.commit_chaos_act("chaos:test:restore_value",-1))
	assert(indicator.change == -1 and inv.chaos == -1)
	var cycle_before: int = inv.chaos_road_cycle
	assert(inv.commit_road_hare_event(cycle_before, -1))
	assert(inv.chaos == -2 and inv.chaos_road_cycle == cycle_before + 1)
	assert(not inv.road_hare_ready())
	assert(not inv.commit_road_hare_event(cycle_before, -1))
	assert(not inv.commit_road_hare_event(cycle_before + 1, -1))
	inv.chaos_road_next_at = 0
	inv.allow_commit = false
	assert(not inv.commit_road_hare_event(cycle_before + 1, -1))
	assert(inv.chaos == -2 and inv.chaos_road_cycle == cycle_before + 1 and inv.chaos_road_next_at == 0)
	inv.allow_commit = true
	inv.chaos = -1
	var saved: Dictionary = inv._build_save_data()
	var restored := TestInventory.new()
	assert(restored._restore_save_data(saved))
	assert(restored.chaos == -1 and restored.has_collected("chaos:test:aid"))
	assert(restored.chaos_road_cycle == cycle_before + 1)
	saved.erase("chaos")
	assert(restored._restore_save_data(saved) and restored.chaos == 0)
	restored.free()
	var town := TOWN.instantiate()
	var road := ROAD.instantiate()
	assert(town.has_node("Gameplay/TownPhysicalHare"))
	assert(road.get_node("Gameplay/TrappedHare").initially_trapped)
	assert(road.get_node("Gameplay/TrappedHare").recurring_rescue)
	assert(road.get_node("Gameplay/TrappedHare").rescue_sites.size() == 3)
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
	# Actual recurring authored actor: cooldown blocks re-entry; next
	# generation is distinct and a completed rescue retires its animal.
	var next_hare := HARE.instantiate()
	next_hare.animal_id = "westwood_trapped_hare_01"
	next_hare.recurring_rescue = true
	next_hare.initially_trapped = true
	next_hare.rescue_sites = PackedVector2Array([Vector2(0,0), Vector2(300,0)])
	host.add_child(next_hare)
	next_hare.bind_chaos(inv,host)
	assert(next_hare.generation == cycle_before + 1)
	assert(next_hare.position == Vector2(300,0))
	next_hare.pick_up(hand)
	next_hare.release_to(host,Vector2(440,0),Vector2.RIGHT,false,actor)
	for i in range(90):
		await physics_frame
		if not next_hare.rescue_pending:
			break
	assert(inv.chaos == -3 and inv.chaos_road_cycle == cycle_before + 2)
	assert(not next_hare.is_in_group("interactable"))
	var blocked_hare := HARE.instantiate()
	blocked_hare.animal_id = "westwood_trapped_hare_01"
	blocked_hare.recurring_rescue = true
	host.add_child(blocked_hare)
	blocked_hare.bind_chaos(inv,host)
	assert(blocked_hare.dead and not blocked_hare.is_in_group("carryable"))
	host.free()
	indicator.free()
	inv.free()
	print("PASS: Chaos policy, atomic saves, rollback, authored animals and rescue landing")
	quit(0)
