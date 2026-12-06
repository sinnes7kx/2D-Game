extends SceneTree
const RULES=preload("res://scripts/character_progression.gd")
const ECHOES=preload("res://scripts/world/quiet_echoes.gd")
const SETS=preload("res://scripts/equipment_set_bonuses.gd")
const WINDOW=preload("res://scripts/ui/progression_crucible_window.gd")
class TestInventory extends "res://scripts/inventory.gd":
	var writable: bool=true
	func save_game() -> bool:
		return writable

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(RULES.level(79)==1 and RULES.level(80)==2)
	assert(RULES.level(RULES.threshold(30))==30)
	assert(not RULES.can_learn("tempo",10000,{}))
	assert(RULES.restore_ranks({"tempo":3,"edge":3},80)=={"edge":1})
	assert(SETS.bonus("vitality_pct",1)==0.0 and SETS.bonus("vitality_pct",2)==6.0)
	assert(SETS.bonus("spell_power_pct",4)==6.0)
	var echo_inv := TestInventory.new()
	assert(echo_inv.commit_quiet_echo("unknown") == ECHOES.Result.FAILED)
	assert(echo_inv.commit_quiet_echo(ECHOES.KEYS[2]) == ECHOES.Result.RECORDED)
	assert(echo_inv.commit_quiet_echo(ECHOES.KEYS[2]) == ECHOES.Result.REPEAT)
	assert(echo_inv.commit_quiet_echo(ECHOES.KEYS[0]) == ECHOES.Result.RECORDED)
	assert(echo_inv.quiet_echo_count() == 2 and echo_inv.character_xp == 0)
	echo_inv.writable = false
	assert(echo_inv.commit_quiet_echo(ECHOES.KEYS[1]) == ECHOES.Result.FAILED)
	assert(echo_inv.quiet_echo_count() == 2 and echo_inv.character_xp == 0)
	echo_inv.writable = true
	assert(echo_inv.commit_quiet_echo(ECHOES.KEYS[1]) == ECHOES.Result.COMPLETE)
	assert(echo_inv.quiet_echo_count() == 3 and echo_inv.character_xp == ECHOES.REWARD_XP)
	assert(echo_inv.commit_quiet_echo(ECHOES.KEYS[1]) == ECHOES.Result.REPEAT and echo_inv.character_xp == ECHOES.REWARD_XP)
	echo_inv.free()
	var capped := TestInventory.new()
	capped.character_xp = RULES.threshold(RULES.MAX_LEVEL)
	for key in ECHOES.KEYS:
		capped.commit_quiet_echo(key)
	assert(capped.quiet_echo_count() == 3 and capped.character_xp == RULES.threshold(RULES.MAX_LEVEL))
	capped.free()
	var inv=TestInventory.new()
	inv.writable=false
	assert(not inv.gain_character_xp(80) and inv.character_xp==0)
	inv.writable=true
	assert(inv.gain_character_xp(80) and inv.character_level()==2)
	assert(not inv.learn_skill_node("endure"))
	inv.writable=false
	assert(not inv.learn_skill_node("vigil") and inv.skill_ranks.is_empty())
	inv.writable=true
	assert(inv.learn_skill_node("vigil") and is_equal_approx(inv.get_stat_total("vitality_pct"),3.0))
	assert(not inv.learn_skill_node("edge"))
	assert(inv.record_archery_best(2))
	inv.writable=false
	assert(not inv.record_archery_best(3) and inv.archery_best_streak==2)
	var template: GhostItemData=load("res://items/moon_gem.tres") as GhostItemData
	assert(template!=null)
	var gems: Array[GhostItemInstance]=[]
	for i in range(3):
		var gem: GhostItemInstance=GhostItemGenerator.create(template,100+i,"normal")
		gems.append(gem)
		inv.contents.append(gem)
		inv.grid_positions.append(Vector2i(i,0))
	var window=WINDOW.new()
	root.add_child(window)
	window.bind_inventory(inv)
	window._populate_gems()
	assert(window.cube_grid.columns==3 and window.cube_slots.size()==12)
	assert(window.bag_slots.size()==12 and window.nodes.size()==RULES.NODES.size())
	assert(window.connections.size()==7)
	for key in window.nodes:
		assert(window.nodes[key].icon!=null and window.nodes[key].text.is_empty())
	assert(window._stage_candidate(gems[0], 5))
	assert(not window._stage_candidate(gems[0], 6))
	assert(window._stage_candidate(gems[1]) and window._stage_candidate(gems[2]))
	assert(not window.transmute.disabled and inv.contents==gems)
	var payload: Dictionary={"owner":window.get_instance_id(),"item":gems[0],"from":5}
	assert(window.can_drop_ingredient(window.cube_slots[8],payload))
	window.drop_ingredient(window.cube_slots[8],payload)
	assert(window.staged[8]==gems[0] and window.staged[5]==null)
	assert(not window.can_drop_ingredient(window.cube_slots[9],payload))
	gems[0].collector_locked=true
	window._populate_gems()
	assert(window.staged[8]==null and window.transmute.disabled)
	assert(not window._stage_candidate(gems[0]))
	gems[0].collector_locked=false
	window._populate_gems()
	assert(window._stage_candidate(gems[0]))
	window._remove_slot(0)
	assert(window.transmute.disabled and inv.contents==gems)
	# Point preview and confirmation are separate; failed commits retain ranks.
	inv.writable=true
	assert(inv.gain_character_xp(120) and inv.character_level()==3)
	window.open_section(0)
	window._learn("edge")
	assert(window.pending_skill=="edge" and not inv.skill_ranks.has("edge"))
	window._cancel_skill()
	window.skill_confirm.hide()
	assert(not inv.skill_ranks.has("edge"))
	window._learn("edge")
	inv.writable=false
	window._commit_skill()
	window.skill_confirm.hide()
	assert(not inv.skill_ranks.has("edge"))
	inv.writable=true
	window._learn("edge")
	window._commit_skill()
	window.skill_confirm.hide()
	assert(int(inv.skill_ranks.get("edge",0))==1)
	window.hide()
	assert(window._selected_count()==0 and inv.contents==gems)
	window.free()
	inv.writable=false
	gems[0].collector_locked=true
	assert(not inv.crucible_eligible(gems[0]))
	gems[0].collector_locked=false
	assert(inv.transmute_sapphires(gems)==null and inv.contents==gems)
	inv.writable=true
	var output: GhostItemInstance=inv.transmute_sapphires(gems)
	assert(output!=null and output.definition.item_id=="condensed_moon_sapphire")
	assert(inv.contents.size()==1 and inv.contents[0]==output)
	assert(is_equal_approx(output.definition.socket_bonus_value,8.0))
	assert(inv.transmute_sapphires(gems)==null)
	inv.free()
	print("Character progression and Crucible smoke passed")
	quit(0)
