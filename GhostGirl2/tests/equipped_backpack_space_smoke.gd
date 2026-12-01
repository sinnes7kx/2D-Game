extends SceneTree
const INVENTORY = preload("res://scripts/inventory.gd")
const SWORD = preload("res://items/vesper_rapier.tres")
const REAPER = preload("res://items/seraph_reaper_v292.tres")
const WAND = preload("res://items/briar_wand.tres")

class FixtureInventory extends "res://scripts/inventory.gd":
	var allow_write: bool = true
	func _commit_inventory_edit() -> bool:
		return allow_write

func _initialize() -> void:
	call_deferred("_verify")

func _put(bag: Node, data: GhostItemData, seed_value: int, pos: Vector2i) -> GhostItemInstance:
	var item: GhostItemInstance = GhostItemGenerator.create(data,seed_value,"rare")
	bag.contents.append(item)
	bag.grid_positions.append(pos)
	return item

func _verify() -> void:
	var bag: FixtureInventory = FixtureInventory.new()
	var a: GhostItemInstance = _put(bag,SWORD,51201,Vector2i(0,0))
	var b: GhostItemInstance = _put(bag,REAPER,51202,Vector2i(2,0))
	assert(bag.equip_at(0))
	assert(bag.get_equipped("sword")==a)
	assert(bag.get_position(0)==Vector2i(-1,-1))
	assert(bag.get_grid_index(0,0,0)==-1)
	assert(bag._fits(a,Vector2i(0,0)))
	assert(not bag.place_or_swap_v284(0,0,0,0,false))
	assert(not bag.can_destroy(0))
	var before: Dictionary = bag._build_save_data()
	bag.allow_write=false
	assert(not bag.equip_at(1))
	assert(not bag.unequip("sword"))
	assert(bag._build_save_data()==before)
	bag.allow_write=true
	assert(bag.equip_at(1))
	assert(bag.get_equipped("sword")==b and bag.get_position(1)==Vector2i(-1,-1))
	assert(bag.get_position(0)==Vector2i(2,0))
	assert(bag.sort_backpack())
	assert(bag.get_position(1)==Vector2i(-1,-1))
	var saved: Dictionary = bag._build_save_data()
	var restored: FixtureInventory = FixtureInventory.new()
	assert(restored._restore_save_data(saved))
	assert(restored.get_equipped("sword").cosmetic_uid==b.cosmetic_uid)
	assert(restored.get_position(restored.equipped_index("sword"))==Vector2i(-1,-1))
	var legacy: Dictionary = saved.duplicate(true)
	legacy["items"][1]["grid_x"]=5
	legacy["items"][1]["grid_y"]=0
	assert(restored._restore_save_data(legacy))
	assert(restored.get_equipped("sword").cosmetic_uid==b.cosmetic_uid)
	assert(restored.get_grid_index(0,5,0)==-1)
	assert(restored.unequip("sword"))
	assert(restored.get_position(1).x>=0)
	var full: FixtureInventory = FixtureInventory.new()
	var heavy: GhostItemInstance = _put(full,REAPER,51203,Vector2i(0,0))
	assert(full.equip_at(0))
	var filler: GhostItemData = preload("res://items/moon_gem.tres")
	assert(full.get_item_size(GhostItemGenerator.create(filler,51210,"normal"))==Vector2i.ONE)
	for y in range(full.GRID_ROWS):
		for x in range(full.GRID_COLUMNS):
			_put(full,filler,60000+y*full.GRID_COLUMNS+x,Vector2i(x,y))
	assert(not full.unequip("sword"))
	assert(full.get_equipped("sword")==heavy)
	assert(full.get_position(0)==Vector2i(-1,-1))
	var full_reload: FixtureInventory = FixtureInventory.new()
	assert(full_reload._restore_save_data(full._build_save_data()))
	assert(full_reload.contents.size()==67 and full_reload.unresolved_backpack.is_empty())
	assert(full_reload.get_equipped("sword").cosmetic_uid==heavy.cosmetic_uid)
	assert(not full_reload.unequip("sword"))
	full_reload.free()
	heavy.ethereal=true
	heavy.max_durability=1
	heavy.durability=1
	full.allow_write=false
	assert(not full.wear_ethereal(heavy) and heavy.durability==1)
	assert(full.get_equipped("sword")==heavy and full.unresolved_backpack.is_empty())
	full.allow_write=true
	assert(full.wear_ethereal(heavy))
	assert(full.get_equipped("sword")==null and full.contents.size()==66)
	assert(full.unresolved_backpack.size()==1)
	assert(full.unresolved_backpack[0]["cosmetic_uid"]==heavy.cosmetic_uid)
	assert(full.unresolved_backpack[0]["durability"]==0)
	var swap: FixtureInventory = FixtureInventory.new()
	var original: GhostItemInstance = _put(swap,REAPER,51204,Vector2i(0,0))
	assert(swap.equip_at(0))
	var wand: GhostItemInstance = _put(swap,WAND,51205,Vector2i(0,0))
	var size: Vector2i = swap.get_item_size(wand)
	for y in range(swap.GRID_ROWS):
		for x in range(swap.GRID_COLUMNS):
			if x<size.x and y<size.y:
				continue
			_put(swap,filler,61000+y*swap.GRID_COLUMNS+x,Vector2i(x,y))
	assert(not swap.equip_at(1))
	assert(swap.get_equipped("sword")==original and swap.get_equipped("wand")==null)
	assert(swap.get_position(1)==Vector2i.ZERO)
	while swap.contents.size()>2:
		swap._remove_item_at(swap.contents.size()-1)
	assert(swap.equip_at(1))
	assert(swap.get_equipped("sword")==null and swap.get_equipped("wand")==wand)
	assert(swap.contents[0]==original and swap.get_position(0).x>=0)
	for node in [bag,restored,full,swap]:
		node.free()
	print("PASS: equipment-only occupancy, freed cells, safe swap/unequip, legacy and current restore")
	quit(0)
