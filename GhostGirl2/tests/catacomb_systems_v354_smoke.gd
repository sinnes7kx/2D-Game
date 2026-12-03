extends SceneTree
const NAV = preload("res://scripts/world/dungeon_navigation_v354.gd")
const BARRIER = preload("res://scripts/world/catacomb_barrier_v353.gd")
const TRAP = preload("res://scripts/world/catacomb_trap_v353.gd")
class FakeInventory extends Node:
	var flags: Dictionary = {}
	var permit: bool = true
	func has_collected(key: String) -> bool:
		return flags.has(key)
	func commit_discovery(key: String) -> bool:
		if not permit:
			return false
		flags[key] = true
		return true

func _initialize() -> void:
	var floor_cells: Dictionary = {}
	for p in [Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(0,1),Vector2i(1,1),Vector2i(2,1)]:
		floor_cells[p] = true
	assert(NAV.route_grid(Vector2i(0,0),Vector2i(2,0),floor_cells,{}).size() == 2)
	assert(NAV.route_grid(Vector2i(0,0),Vector2i(2,0),floor_cells,{Vector2i(1,0):true}).size() == 4)
	assert(NAV.route_grid(Vector2i(0,0),Vector2i(2,0),floor_cells,{Vector2i(1,0):true,Vector2i(1,1):true}).is_empty())
	var inv := FakeInventory.new()
	var wall := BARRIER.new()
	wall.discovery_id = "test_wall"
	wall.restore_from_inventory(inv)
	inv.permit = false
	assert(not wall.on_melee_contact_v353(false,10.0))
	assert(not wall.opened and not wall.opening and not inv.has_collected("test_wall"))
	inv.flags["test_wall"] = true
	wall.restore_from_inventory(inv)
	assert(wall.opened and wall.alpha == 0.0)
	wall.free()
	inv.free()
	var trap := TRAP.new()
	trap.armed = false
	assert(trap.trigger_manual_v354())
	assert(trap.warning)
	assert(not trap.trigger_manual_v354())
	trap.free()
	for key in ["entry","ossuary","cistern","watch","sanctum"]:
		var scene: PackedScene = load("res://scenes/rooms/catacomb_ashen_" + key + ".tscn")
		assert(scene != null)
		var room: Node = scene.instantiate()
		var nav: Node = room.get_node("Gameplay/DungeonNavigationV354")
		assert(nav.floor_centers.size() >= 50)
		assert(room.has_node("Gameplay/CatacombDevicesV353"))
		room.free()
	var entry: Node=load("res://scenes/rooms/catacomb_ashen_entry.tscn").instantiate()
	var floor: Dictionary={}
	for p in entry.get_node("Gameplay/DungeonNavigationV354").floor_centers:
		floor[Vector2i(floori(p.x/144.0),floori(p.y/144.0))]=true
	var west:=Vector2i(2,4)
	var east:=Vector2i(13,4)
	var start:=Vector2i(1,6)
	var gallery:=Vector2i(15,3)
	assert(NAV.route_grid(start,gallery,floor,{west:true,east:true}).is_empty())
	assert(not NAV.route_grid(start,gallery,floor,{west:true}).is_empty())
	assert(not NAV.route_grid(start,gallery,floor,{east:true}).is_empty())
	assert(not NAV.route_grid(gallery,Vector2i(2,3),floor,{west:true,east:true}).is_empty())
	assert(not NAV.route_grid(gallery,Vector2i(17,3),floor,{west:true,east:true}).is_empty())
	var shortcut: Node=entry.get_node("Gameplay/CatacombDevicesV353/PilgrimStairGate")
	assert(shortcut.kind=="stair" and shortcut.discovery_id=="catacomb_pilgrim_stair_shortcut")
	assert(not shortcut.on_melee_contact_v353(true,100.0))
	var saved:=FakeInventory.new()
	saved.flags[shortcut.discovery_id]=true
	shortcut.restore_from_inventory(saved)
	assert(shortcut.opened)
	saved.free()
	entry.free()
	print("Catacomb systems v354 checks complete")
	quit()
