extends SceneTree
const PATTERNS=preload("res://scripts/combat/warden_patterns_v360.gd")
const TACTICS=preload("res://scripts/combat/warden_tactics_v352.gd")
const NAV=preload("res://scripts/world/dungeon_navigation_v354.gd")

func _initialize() -> void:
	assert(PATTERNS.choose(3,1,80.0,100.0,false)=="sweep")
	assert(PATTERNS.choose(4,1,80.0,100.0,false)=="thrust")
	assert(PATTERNS.choose(2,2,60.0,100.0,true)=="thrust")
	assert(PATTERNS.choose(2,2,40.0,100.0,true)=="pulse")
	assert(PATTERNS.contact("thrust",Vector2(170,20),Vector2.RIGHT,false))
	assert(not PATTERNS.contact("thrust",Vector2(170,25),Vector2.RIGHT,false))
	assert(not PATTERNS.contact("sweep",Vector2(-40,0),Vector2.RIGHT,false))
	assert(PATTERNS.contact("pulse",Vector2(-80,0),Vector2.RIGHT,false))
	assert(not PATTERNS.contact("pulse",Vector2(-80,0),Vector2.RIGHT,true))
	assert(not PATTERNS.parryable("pulse"))
	assert(TACTICS.choose(3,2,false,100.0)==0)
	assert(TACTICS.choose(4,3,false,100.0)==TACTICS.EVADE)
	var cells: Dictionary={Vector2i(0,0):true,Vector2i(1,0):true,Vector2i(2,0):true,Vector2i(0,1):true,Vector2i(1,1):true,Vector2i(2,1):true}
	assert(NAV.route_grid(Vector2i.ZERO,Vector2i(2,0),cells,{Vector2i(1,0):true}).size()==4)
	for key in ["watch","cistern","sanctum"]:
		var scene: PackedScene=load("res://scenes/rooms/catacomb_ashen_"+key+".tscn")
		assert(scene!=null)
		var room: Node=scene.instantiate()
		if key=="sanctum":
			assert(bool(room.get_node("Gameplay/Enemies/Guardian").get("last_warden_v360")))
		room.free()
	print("Warden patterns v360 checks complete")
	quit()
