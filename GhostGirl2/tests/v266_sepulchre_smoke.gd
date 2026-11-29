extends SceneTree
const HUNTER = preload("res://scripts/gothic_hunter.gd")
const TRIAL = preload("res://scripts/sepulchre_gauntlet_v266.gd")
func _initialize() -> void:
	assert(TRIAL.recipe(3,2).has("graveguard"))
	assert(TRIAL.recipe(3,3)[0]=="elite_graveguard")
	assert(HUNTER.graveguard_contact(Vector2(140,0),Vector2.RIGHT,122.0))
	assert(not HUNTER.graveguard_contact(Vector2(-90,0),Vector2.RIGHT,122.0))
	assert(not HUNTER.graveguard_contact(Vector2(147,0),Vector2.RIGHT,122.0))
	var road: Node2D=load("res://scenes/rooms/ashen_causeway.tscn").instantiate()
	for id in ["GraveguardWest","GraveguardEast"]:
		assert(road.get_node("Gameplay/Enemies/"+id).get("archetype")=="graveguard")
	road.free()
	var paths: Array[String] = ["sepulchre_ossuary","sepulchre_thorn","sepulchre_crownless"]
	for d in range(1,4):
		var packed: PackedScene = load("res://scenes/rooms/"+paths[d-1]+".tscn")
		var chamber: Node2D = packed.instantiate() as Node2D
		var altar: Node = chamber.get_node("Gameplay/SepulchreAltar")
		assert(int(altar.get("depth"))==d)
		assert(bool(altar.call("can_awaken_seal")))
		var seal1: Node2D = chamber.get_node("Gameplay/RitualSeal1") as Node2D
		var seal2: Node2D = chamber.get_node("Gameplay/RitualSeal2") as Node2D
		assert(seal1.position.distance_to(seal2.position)>500.0)
		assert(not bool(seal1.get("awakened")) and not bool(seal2.get("awakened")))
		assert(not str(seal1.call("interact")).is_empty())
		assert(int(altar.get("awakened_seals"))==1)
		assert(str(seal1.call("interact")).is_empty())
		assert(not str(seal2.call("interact")).is_empty())
		assert(int(altar.get("awakened_seals"))==2 and not bool(altar.call("can_awaken_seal")))
		var wells: Node = chamber.get_node("Gameplay/SpawnWells")
		assert(wells.get_child_count()==6)
		for w in range(1,4):
			var lineup: Array[String] = TRIAL.recipe(d,w)
			assert(lineup.size()>0 and lineup.size()<=wells.get_child_count())
			var chosen: Array[int] = TRIAL.well_order(1234+d*100+w,wells.get_child_count(),lineup.size())
			assert(chosen.size()==lineup.size())
			assert(chosen==TRIAL.well_order(1234+d*100+w,wells.get_child_count(),lineup.size()))
			for index in chosen:
				assert(index>=0 and index<wells.get_child_count() and chosen.count(index)==1)
			if w==3:
				assert(lineup[0].begins_with("elite_"))
		if d<3:
			assert(not bool(chamber.get_node("Gameplay/Portals/Descent").get("opened")))
			assert(chamber.get_node("Gameplay/Portals/Descent").get("destination")==paths[d])
		assert(bool(chamber.get_node("Gameplay/Portals/Retreat").get("opened")))
		chamber.free()
	assert(HUNTER.thorn_pulse_contact(Vector2(158,0),false))
	assert(not HUNTER.thorn_pulse_contact(Vector2(159,0),false))
	assert(not HUNTER.thorn_pulse_contact(Vector2(10,0),true))
	var forest: Node2D=load("res://scenes/rooms/moonthorn_woods.tscn").instantiate()
	var vigil: Node=forest.get_node("Gameplay/SepulchreAltar")
	assert(vigil.get("woodland_vigil"))
	assert(vigil.call("_lineup",1)==["wraith","mourner","wraith"])
	assert(vigil.call("_lineup",2).size()==3)
	assert(vigil.call("_lineup",3)==["elite_thorn_sentinel","wraith"])
	assert(forest.get_node("Gameplay/SpawnWells").get_child_count()==6)
	assert(not bool(vigil.get("reward_claimed")))
	assert(not str(forest.get_node("Gameplay/RitualSeal1").call("interact")).is_empty())
	assert(not str(forest.get_node("Gameplay/RitualSeal2").call("interact")).is_empty())
	assert(str(vigil.call("prompt_text"))=="E  BEGIN MOONTHORN VIGIL")
	assert(not forest.has_node("Gameplay/Portals/Descent"))
	forest.free()
	print("v266 Sepulchre and optional Moonthorn Vigil layout and geometry assertions passed")
	quit()
