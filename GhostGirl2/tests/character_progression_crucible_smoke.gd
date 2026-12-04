extends SceneTree
const RULES=preload("res://scripts/character_progression.gd")
const SETS=preload("res://scripts/equipment_set_bonuses.gd")
class TestInventory extends "res://scripts/inventory.gd":
	var writable: bool=true
	func save_game() -> bool:
		return writable

func _initialize() -> void:
	assert(RULES.level(79)==1 and RULES.level(80)==2)
	assert(RULES.level(RULES.threshold(30))==30)
	assert(not RULES.can_learn("tempo",10000,{}))
	assert(RULES.restore_ranks({"tempo":3,"edge":3},80)=={"edge":1})
	assert(SETS.bonus("vitality_pct",1)==0.0 and SETS.bonus("vitality_pct",2)==6.0)
	assert(SETS.bonus("spell_power_pct",4)==6.0)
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
