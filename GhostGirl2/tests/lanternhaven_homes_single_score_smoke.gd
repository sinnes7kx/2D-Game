extends SceneTree
const SCORE=preload("res://scripts/world/continuous_score_v315.gd")
const AUDIO=preload("res://scripts/world/room_soundscape.gd")
const DETAIL=preload("res://scripts/lanternhaven_atmosphere_v290.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const GAME=preload("res://scripts/game.gd")
const FORGE=preload("res://scripts/world/living_forge_v335.gd")
class TestInventory extends "res://scripts/inventory.gd":
	var allow_commit: bool = true
	func _commit_inventory_edit() -> bool:
		return allow_commit

func _test_forge() -> void:
	var inv = TestInventory.new()
	var weapon: GhostItemInstance = GhostItemGenerator.create(load("res://items/dusk_needle.tres") as GhostItemData, 42, "rare")
	inv.contents.append(weapon)
	inv.equipment["sword"] = 0
	inv.rainbow_balance = 6
	var before: Dictionary = inv._serialize_item(weapon, Vector2i(-1, -1))
	before.erase("forge_rank_v334")
	var damage: float = weapon.weapon_damage()
	inv.allow_commit = false
	assert(not inv.temper_equipped_v334(weapon, 0))
	assert(inv.rainbow_balance == 6 and weapon.forge_rank_v334 == 0)
	inv.allow_commit = true
	for rank in range(3):
		assert(inv.temper_equipped_v334(weapon, rank))
	assert(inv.rainbow_balance == 0 and weapon.forge_rank_v334 == 3)
	assert(weapon.weapon_damage() >= damage and weapon.weapon_damage() == weapon.weapon_damage_at_forge_rank_v334(3))
	assert(not inv.temper_equipped_v334(weapon, 3))
	var after: Dictionary = inv._serialize_item(weapon, Vector2i(-1, -1))
	var restored: GhostItemInstance = inv._deserialize_item(after)
	assert(restored.forge_rank_v334 == 3 and restored.weapon_damage() == weapon.weapon_damage())
	after.erase("forge_rank_v334")
	assert(before == after)
	assert(inv._deserialize_item(before).forge_rank_v334 == 0)
	inv.free()

func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	_test_forge()
	_test_materials_v340()
	_test_guardian_v340()
	_test_neighborhood_v340()
	_test_schedule_v340()
	_test_kingdom_v350()
	_test_awareness_v351()
	_test_warden_v352()
	_test_recipes_v340()
	_test_depths_v340()
	var impact: AudioStreamWAV = FORGE.strike_stream()
	assert(impact.loop_mode == AudioStreamWAV.LOOP_DISABLED and impact.get_length() > 0.25 and impact.get_length() < 0.4)
	SETTINGS.loaded=true
	SETTINGS.music_preset=4
	var first: AudioStreamPlayer=SCORE.new()
	root.add_child(first)
	var second: AudioStreamPlayer=SCORE.new()
	second.call("set_room","lanternhaven")
	root.add_child(second)
	assert(first.get("retired") and not first.playing and not first.is_processing())
	assert(get_nodes_in_group("continuous_score_v315").size()==1)
	assert(second.stream==second.get("town"))
	var town: Node2D=load(GAME.ROOMS["lanternhaven"]).instantiate()
	var east: Node2D=load(GAME.ROOMS["lanternhaven_east_house"]).instantiate()
	assert(east.has_node("Gameplay/ResidentsV317/Mirelle") and east.has_node("Gameplay/ResidentsV317/Yselle"))
	var art_paths: Dictionary={}
	for id in ["lanternhaven_west_workshop","lanternhaven_merchant_home"]:
		assert(SCORE.track_for(id)=="town")
		assert(town.has_node("Portals/"+id) and town.has_node("SpawnPoints/From_"+id))
		var home: Node2D=load(GAME.ROOMS[id]).instantiate()
		assert(home.has_node("Portals/lanternhaven") and home.has_node("SpawnPoints/From_lanternhaven"))
		assert(home.get_node("Gameplay/ResidentsV317").get_child_count()==1)
		if id == "lanternhaven_west_workshop":
			var forge: Node2D = home.get_node("Gameplay/LivingForgeV335")
			assert(forge.get_node(forge.smith_path).name == "Edrin")
		var art: Sprite2D=home.get_node("PaintedRoom")
		assert(art.texture!=null and art.texture.get_size()==Vector2(600,400))
		art_paths[art.texture.resource_path]=true
		second.call("set_room",id)
		assert(second.stream==second.get("town"))
		home.free()
	assert(art_paths.size()==2)
	town.free()
	east.free()
	second.free()
	first.free()
	# Without a score or imported crypt ambience, silence is intentional.
	var empty_room: Node2D=Node2D.new()
	root.add_child(empty_room)
	var soundscape: Node=AUDIO.new()
	soundscape.call("setup","moonwake_crypt",empty_room)
	empty_room.add_child(soundscape)
	assert(not soundscape.get("using_fallback_score"))
	empty_room.free()
	print("PASS: single score owner, populated home scenes, distinct interior textures and town links")
	quit(0)

func _test_materials_v340() -> void:
	var inv = TestInventory.new()
	var weapon: GhostItemInstance = GhostItemGenerator.create(load("res://items/dusk_needle.tres") as GhostItemData, 42, "normal")
	var spare: GhostItemInstance = GhostItemGenerator.create(load("res://items/dusk_needle.tres") as GhostItemData, 43, "normal")
	inv.contents.assign([weapon, spare])
	inv.grid_positions.assign([Vector2i(-1, -1), Vector2i(0, 0)])
	inv.equipment["sword"] = 0
	inv.allow_commit = false
	assert(not inv.claim_material_cache_v340("v340_cellar_iron"))
	assert(inv.iron_v340 == 0 and not inv.has_collected("v340_cellar_iron"))
	inv.allow_commit = true
	assert(inv.claim_material_cache_v340("v340_cellar_iron"))
	assert(not inv.claim_material_cache_v340("v340_cellar_iron"))
	assert(inv.claim_material_cache_v340("v340_loft_ash"))
	assert(inv.salvage_yield_v340(0) == Vector2i.ZERO)
	assert(not inv.salvage_candidates_v340().has(weapon))
	spare.collector_favorite = true
	assert(inv.salvage_yield_v340(1) == Vector2i.ZERO)
	spare.collector_favorite = false
	assert(inv.salvage_candidates_v340().has(spare))
	inv.allow_commit = false
	assert(not inv.salvage_weapon_v340(spare))
	assert(inv.contents.size() == 2 and inv.iron_v340 == 3)
	inv.allow_commit = true
	assert(inv.salvage_weapon_v340(spare))
	assert(inv.contents.size() == 1 and inv.iron_v340 == 4)
	assert(inv.get_equipped("sword") == weapon)
	inv.allow_commit = false
	assert(not inv.temper_materials_v340(weapon, 0))
	assert(inv.iron_v340 == 4 and inv.ash_v340 == 2)
	inv.allow_commit = true
	assert(inv.temper_materials_v340(weapon, 0))
	assert(weapon.forge_rank_v334 == 1 and inv.iron_v340 == 2 and inv.ash_v340 == 1)
	var saved: Dictionary = inv._build_save_data()
	assert(saved["iron_v340"] == 2 and saved["ash_v340"] == 1)
	inv.free()

func _test_depths_v340() -> void:
	var ids: Array[String] = ["lanternhaven_east_cellar", "haven_undercroft", "haven_cistern", "haven_buried_chapel", "haven_ancient_forge"]
	var textures: Dictionary = {}
	for i in range(1, ids.size()):
		var id: String = ids[i]
		var view: Node2D = load(GAME.ROOMS[id]).instantiate()
		assert(SCORE.track_for(id) == "depths")
		assert(view.has_node("SpawnPoints/From_" + ids[i-1]))
		assert(view.has_node("Gameplay/Portals/" + ids[i-1]))
		if i + 1 < ids.size():
			assert(view.has_node("SpawnPoints/From_" + ids[i+1]))
			assert(view.has_node("Gameplay/Portals/" + ids[i+1]))
		assert(view.get_node("Gameplay/Enemies").get_child_count() == 3)
		var art: Sprite2D = view.get_node("PaintedRoom")
		assert(art.texture.get_size() == Vector2(1800, 1000))
		textures[art.texture.resource_path] = true
		view.free()
	assert(textures.size() == 4)

func _test_recipes_v340() -> void:
	var inv = TestInventory.new()
	inv.iron_v340 = 20
	inv.ash_v340 = 12
	assert(inv.artisan_recipe_quote_v340("fletcher").has("error"))
	inv.collected_pickups["v340_undercroft_iron"] = true
	inv.collected_pickups["v340_cistern_ash"] = true
	inv.allow_commit = false
	assert(not inv.craft_artisan_recipe_v340("fletcher"))
	assert(inv.iron_v340 == 20 and inv.ash_v340 == 12)
	assert(not inv.has_collected("v340_recipe_fletcher"))
	assert(not inv.distill_ash_v340())
	inv.allow_commit = true
	assert(inv.craft_artisan_recipe_v340("fletcher"))
	assert(inv.has_item("moonbriar_bow_v340"))
	assert(not inv.craft_artisan_recipe_v340("fletcher"))
	assert(inv.iron_v340 == 14 and inv.ash_v340 == 9)
	assert(inv.craft_artisan_recipe_v340("alchemist"))
	assert(inv.has_item("silverveil_talisman_v340"))
	assert(inv.distill_ash_v340())
	assert(inv.iron_v340 == 7 and inv.ash_v340 == 5)
	inv.free()

func _test_guardian_v340() -> void:
	var hunter = preload("res://scripts/gothic_hunter.gd")
	assert(hunter.foundry_pattern_v340(1, 240.0, 240.0) == "cleave")
	assert(hunter.foundry_pattern_v340(2, 60.0, 240.0) == "line")
	var foundry: Node2D = load(GAME.ROOMS["haven_ancient_forge"]).instantiate()
	assert(foundry.get_node("Gameplay/Enemies/Encounter2").foundry_guardian_v340)
	assert(foundry.get_node("Gameplay/V202WorldPuzzles/Seal").required_discovery_v340 == "v340_foundry_guardian_defeated")
	foundry.free()

func _test_neighborhood_v340() -> void:
	var town: Node2D = load(GAME.ROOMS["lanternhaven"]).instantiate()
	for id in ["lanternhaven_fletcher_lodge", "lanternhaven_apothecary"]:
		assert(town.has_node("Portals/" + id) and town.has_node("SpawnPoints/From_" + id))
		var room: Node2D = load(GAME.ROOMS[id]).instantiate()
		assert(room.has_node("Portals/lanternhaven"))
		assert(room.get_node("Gameplay/ResidentsV317").get_child_count() == 1)
		assert(SCORE.track_for(id) == "town")
		room.free()
	town.free()

func _test_schedule_v340() -> void:
	var schedule = preload("res://scripts/world/village_schedule_v340.gd")
	assert(schedule.phase_at(0.0) == 0 and schedule.phase_at(180.0) == 1 and schedule.phase_at(720.0) == 0)
	for phase in range(4):
		for resident in schedule.LOCATIONS:
			var count: int = 0
			for id in ["lanternhaven", "lanternhaven_east_house", "lanternhaven_west_workshop", "lanternhaven_merchant_home", "lanternhaven_fletcher_lodge", "lanternhaven_apothecary"]:
				if schedule.present(resident, id, phase):
					count += 1
			assert(count == 1)
	assert(schedule.present("Sable", "lanternhaven", 1))

func _test_kingdom_v350() -> void:
	var ids: Array[String] = ["kingdom_sootgate", "kingdom_glasswater", "kingdom_thorn_archive", "kingdom_bell_ossuary", "kingdom_warden_bridge", "kingdom_crown_court", "kingdom_astral_garden", "kingdom_queens_reliquary"]
	var textures: Dictionary = {}
	var coffer_ids: Dictionary = {}
	var relic_ids: Dictionary = {}
	for id in ids:
		var view: Node2D = load(GAME.ROOMS[id]).instantiate()
		assert(SCORE.track_for(id) == "depths")
		var art: Sprite2D = view.get_node("PaintedRoom")
		assert(art.texture.get_size() == Vector2(2100,1320))
		textures[art.texture.resource_path] = true
		for portal in view.get_node("Gameplay/Portals").get_children():
			var destination: String = str(portal.get("destination"))
			assert(GAME.ROOMS.has(destination))
			assert(view.has_node("SpawnPoints/From_" + destination))
			var other: Node2D = load(GAME.ROOMS[destination]).instantiate()
			assert(other.has_node("Gameplay/Portals/" + id))
			other.free()
		for coffer in view.get_node("Gameplay/TreasureChests").get_children():
			assert(not coffer_ids.has(coffer.chest_id))
			coffer_ids[coffer.chest_id] = true
			assert(coffer.loot_data != null and not relic_ids.has(coffer.loot_data.item_id))
			relic_ids[coffer.loot_data.item_id] = true
		view.free()
	assert(textures.size() == 8 and coffer_ids.size() == 20 and relic_ids.size() == 20)
	var hunter = preload("res://scripts/gothic_hunter.gd")
	assert(hunter.kingdom_pattern_v350(2, 1, 100.0, 420.0) == "line")
	assert(GAME.KINGDOM_GATES_V350["kingdom_thorn_archive>kingdom_warden_bridge"].size() == 2)

func _test_awareness_v351() -> void:
	var awareness = preload("res://scripts/combat/human_awareness_v351.gd")
	assert(awareness.sight_gain(100.0, 400.0, 1.0, false) > awareness.sight_gain(100.0, 400.0, 0.4, false))
	assert(awareness.sight_gain(100.0, 400.0, 1.0, true) < awareness.sight_gain(100.0, 400.0, 1.0, false))
	assert(awareness.sight_gain(100.0, 400.0, -0.5, false) == 0.0)
	assert(awareness.sight_gain(450.0, 400.0, 1.0, false) == 0.0)

func _test_warden_v352() -> void:
	var art = preload("res://scripts/combat/warden_art_v352.gd")
	var tactics = preload("res://scripts/combat/warden_tactics_v352.gd")
	assert(art.direction_row(Vector2.DOWN) == 0 and art.direction_row(Vector2.RIGHT) == 1 and art.direction_row(Vector2.UP) == 2 and art.direction_row(Vector2.LEFT) == 3)
	assert(art.pose(Vector2.RIGHT,false,true,0.0) == Rect2(768,256,256,256))
	assert(tactics.defense_multiplier(tactics.PARRY,0.24,true,false) == 0.0)
	assert(tactics.defense_multiplier(tactics.PARRY,0.24,true,true) == 1.0)
	assert(tactics.defense_multiplier(tactics.GUARD,0.2,false,false) == 1.0)
	assert(tactics.defense_multiplier(tactics.GUARD,0.2,true,false) < 1.0)
