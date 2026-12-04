extends SceneTree
const DARK=preload("res://scripts/world/catacomb_darkness_v365.gd")
const NAV=preload("res://scripts/world/dungeon_navigation_v354.gd")
func _initialize() -> void:
	assert(DARK.is_catacomb("catacomb_ashen_entry"))
	assert(not DARK.is_catacomb("lanternhaven"))
	assert(DARK.AMBIENT.r>=0.25 and DARK.AMBIENT.r<0.4)
	var scene: PackedScene=load("res://scenes/rooms/catacomb_ashen_entry.tscn")
	assert(scene!=null)
	var room: Node=scene.instantiate()
	var floor: Dictionary={}
	for point in room.get_node("Gameplay/DungeonNavigationV354").floor_centers:
		floor[Vector2i(floori(point.x/144.0),floori(point.y/144.0))]=true
	var start:=Vector2i(1,6)
	var goal:=Vector2i(15,3)
	assert(NAV.route_grid(start,goal,floor,{Vector2i(13,4):true,Vector2i(2,4):true}).is_empty())
	assert(not NAV.route_grid(start,goal,floor,{}).is_empty())
	var gate: Node=room.get_node("Gameplay/CatacombDevicesV353/GalleryGateV365")
	assert(gate.kind=="stair")
	assert(not gate.on_melee_contact_v353(true,100.0))
	assert(room.has_node("SpawnPoints/From_catacomb_ashen_cistern"))
	room.free()
	print("Catacomb darkness and gallery scene checks complete")
	quit()
