extends SceneTree
const HUNTER=preload("res://scripts/gothic_hunter.gd")
## Runs real hunter physics against the actual reconstructed room collision polygons.
## No normal save, game HUD, item generation, or damage contact.
class DummyPlayer extends CharacterBody2D:
	var sneaking_v351: bool=false
	var attack_time_left: float=0.0
	var healing_time_left: float=0.0
	var heavy_attack: bool=false
	var jump_time_left: float=0.0
	func receive_damage(_amount: float,_source: Vector2) -> void:
		pass

func _initialize() -> void:
	call_deferred("_verify")

func _fixture(room_key: String, encounter: String, at: Vector2, target: Vector2, archetype: String = "") -> Dictionary:
	var packed: PackedScene=load("res://scenes/rooms/catacomb_ashen_"+room_key+".tscn")
	assert(packed!=null)
	var authored: Node=packed.instantiate()
	var walls: Node2D=authored.get_node("Collisions") as Node2D
	var hunter: CharacterBody2D=authored.get_node("Gameplay/Enemies/"+encounter) as CharacterBody2D
	walls.get_parent().remove_child(walls)
	hunter.get_parent().remove_child(hunter)
	authored.free()
	var world:=Node2D.new()
	root.add_child(world)
	world.add_child(walls)
	var player:=DummyPlayer.new()
	player.position=target
	player.collision_layer=0
	player.collision_mask=0
	player.add_to_group("ghost_girl_player")
	world.add_child(player)
	hunter.position=at
	if not archetype.is_empty():
		hunter.set("archetype", archetype)
	world.add_child(hunter)
	hunter.set("state",HUNTER.PURSUE)
	hunter.set("awareness_v351",1.0)
	hunter.set("footwork_wait",0.0)
	return {"world":world,"hunter":hunter,"player":player}

func _verify() -> void:
	var fixture: Dictionary=_fixture("entry","Encounter2",Vector2(2088,936),Vector2(2180,936))
	var hunter: CharacterBody2D=fixture["hunter"]
	var player: CharacterBody2D=fixture["player"]
	var origin: Vector2=hunter.global_position
	for i in range(13):
		await physics_frame
	assert(hunter.global_position.distance_to(origin)>3.0,"Warden should move on real room geometry")
	assert(absf(hunter.global_position.y-origin.y)>2.0,"Warden should strafe")
	assert(int(hunter.get("state"))==HUNTER.PURSUE)
	# Keep the dummy in a nearby clear attack lane once footwork completes.
	var warning_seen: bool=false
	for i in range(150):
		player.global_position=hunter.global_position+Vector2(70.0,0.0)
		await physics_frame
		if int(hunter.get("state"))==HUNTER.WARN:
			warning_seen=true
			break
	assert(warning_seen,"Footwork must eventually yield to a committed attack")
	var locked: Vector2=hunter.get("last_target")
	var committed_at: Vector2=hunter.global_position
	player.global_position=committed_at+Vector2(0,70)
	for i in range(5):
		await physics_frame
	assert(hunter.get("last_target")==locked,"Warning cannot track a dodging target")
	assert(hunter.global_position.distance_to(committed_at)<0.5,"Warning must not slide")
	var world: Node=fixture["world"]
	world.free()
	await physics_frame
	fixture=_fixture("cistern","Encounter3",Vector2(2088,936),Vector2(2218,936),"occultist")
	hunter=fixture["hunter"]
	player=fixture["player"]
	origin=hunter.global_position
	var initial_distance: float=origin.distance_to(player.global_position)
	for i in range(13):
		await physics_frame
	assert(hunter.global_position.distance_to(origin)>3.0,"Occultist should reposition")
	assert(hunter.global_position.distance_to(player.global_position)>initial_distance,"Close pressure should cause a retreat")
	assert(absf(hunter.global_position.y-origin.y)>1.0,"Retreat should include lateral movement")
	world=fixture["world"]
	world.free()
	print("PASS: actual Warden and Occultist movement in reconstructed wall geometry")
	quit(0)
