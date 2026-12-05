extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")
const CRYPT = preload("res://scenes/rooms/moonwake_crypt.tscn")
const SANCTUM = preload("res://scenes/rooms/sanctum.tscn")
const INV = preload("res://scripts/inventory.gd")
const VAULT = preload("res://scripts/collection_vault_v181.gd")
var permitted: bool = false

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var town: Node2D = TOWN.instantiate()
	root.add_child(town)
	var bg: Sprite2D = town.get_node("PaintedRoom")
	if bg.get_meta("logical_room_size") != Vector2(7200,4800) or town.get_node("Collision").get_child_count() < 10:
		_fail("Town dimensions or collision missing")
		return
	var surface: ShaderMaterial = bg.material as ShaderMaterial
	var door: Node2D = town.get_node_or_null("Gameplay/Stashes/StashDoor") as Node2D
	if surface == null or not surface.get_shader_parameter("materials") is Texture2D or not surface.get_shader_parameter("roads") is Texture2D:
		_fail("Town surface material is missing its atlas or mask")
		return
	if door == null or not door.is_in_group("town_stash") or not door.is_in_group("interactable") or bool(door.get("show_chest")) or door.get_node("Art").texture.get_size() != Vector2(192, 284):
		_fail("Textured stash door is missing its shared interaction")
		return
	var portals_path := "Gameplay/Portals" if town.has_node("Gameplay/Portals") else "Portals"
	var plaza: Sprite2D = town.get_node_or_null("PlazaStonework") as Sprite2D
	var hearth: Node2D = town.get_node("Gameplay/Effects/GatheringHearth") as Node2D
	var footprint: StaticBody2D = town.get_node("Collision/Fountain") as StaticBody2D
	var shape: RectangleShape2D = footprint.get_node("Shape").shape as RectangleShape2D
	if plaza == null or plaza.texture == null or not plaza.texture.resource_path.ends_with(".png") or plaza.texture.get_size() != Vector2(856, 646) or plaza.position != footprint.position or plaza.z_index <= bg.z_index or plaza.z_index >= 0:
		_fail("Textured plaza is missing, out of place or above gameplay")
		return
	if shape.size != Vector2(215, 138) or footprint.position != Vector2(3600, 2387) or hearth.position != Vector2(3600, 2382):
		_fail("Art replacement moved the hearth effect or collision")
		return
	for lamp_name in ["PlazaLanternWest", "PlazaLanternEast"]:
		var lamp: Sprite2D = town.get_node_or_null(lamp_name) as Sprite2D
		if lamp == null or lamp.texture == null or lamp.z_index <= plaza.z_index or lamp.z_index >= 0:
			_fail("Plaza lantern must render above the stonework and below gameplay")
			return
	var lanterns: Array[Node] = town.find_children("*", "Sprite2D", true, false)
	var textured_lamps: int = 0
	for sprite: Sprite2D in lanterns:
		if sprite.texture != null and sprite.texture.resource_path.ends_with("/westwood_roadside_lantern.webp"):
			textured_lamps += 1
	if textured_lamps != 22:
		_fail("Town must use the shared textured lantern at every outdoor fixture")
		return
	var fixture_positions: Dictionary = {}
	for sprite: Sprite2D in lanterns:
		if sprite.texture != null and sprite.texture.resource_path.ends_with("/westwood_roadside_lantern.webp"):
			assert(not fixture_positions.has(sprite.global_position), "Duplicate lantern fixture")
			fixture_positions[sprite.global_position] = true
			assert(sprite.owner == town, "Every physical lantern must be scene-authored")
	for index in range(9):
		var fixture: Node2D = town.get_node("Gameplay/Effects/TrailLantern%02d" % index)
		assert(fixture.get_node("Ironwork").owner == town)
		assert(fixture.get("kind") == "lantern")
	var light_count: int = town.get_node("RuntimeTownLights").get_child_count()
	town.call("_ready")
	assert(town.get_node("RuntimeTownLights").get_child_count() == light_count)
	assert(town.window_lights.size() == 6)
	var repeated_lamps: int = 0
	for sprite: Sprite2D in town.find_children("*", "Sprite2D", true, false):
		if sprite.texture != null and sprite.texture.resource_path.ends_with("/westwood_roadside_lantern.webp"):
			repeated_lamps += 1
	assert(repeated_lamps == textured_lamps, "Rebuilding light sources must not spawn scenery")
	for roof_name: String in ["StashForeground", "ChapelForeground", "EastHouseForeground", "WorkshopForeground", "MerchantForeground"]:
		var roof: Sprite2D = town.get_node(roof_name)
		if roof.texture == null or not roof.texture.resource_path.ends_with(".webp") or roof.z_index <= 8:
			_fail("House foreground must match the backdrop and cover the character: " + roof_name)
			return
	var woodland: Node2D = town.get_node("Forest")
	if woodland.get_child_count() < 200 or woodland.get_node("Pine000/Canopy").scale.y * 608.0 < 570.0:
		_fail("The expanded woodland must have mature trees")
		return
	if town.window_lights.is_empty() or town.window_lights.size() >= 14:
		_fail("Only the lit windows should have dynamic lights")
		return
	for destination: String in ["westwood_road", "moonwake_crypt", "colosseum"]:
		var exit: Node2D = town.get_node("Portals/" + destination)
		var arrival: Node2D = town.get_node("SpawnPoints/From_" + destination)
		if not exit.has_meta("walk_exit") or exit.global_position.distance_to(arrival.global_position) < 160.0:
			_fail("Road arrival must clear the automatic exit: " + destination)
			return
	var animated: Node2D = town.get_node("Portals/lanternhaven_east_house")
	var width: float = animated.leaf.scale.x
	await animated.play_entry()
	if animated.leaf.scale.x >= width * 0.3:
		_fail("The oak door did not visibly swing open")
		return
	animated.reset_entry()
	var walker := Node2D.new()
	town.add_child(walker)
	walker.position = Vector2(2025, 1510)
	town.call("bind_player_depth", walker)
	var house: Sprite2D = town.get_node("StashForeground")
	if house.z_index != 9:
		_fail("The stash roof should cover a player on the far side")
		return
	walker.position.y = 1900.0
	await process_frame
	await process_frame
	if house.z_index >= 3:
		_fail("A player passing the front door must render over the house")
		return
	walker.free()
	await physics_frame
	var range_stand: Node2D = town.get_node("Gameplay/V202Range/FletcherRange")
	assert(range_stand.position == Vector2(4210, 2880))
	assert(range_stand.get_child_count() == 3)
	var dummies: Node2D = town.get_node("Gameplay/PracticeDummiesV260")
	assert(dummies.get_child_count() == 3)
	for index in range(3):
		var vane: Node2D = range_stand.get_node("Vane%02d" % (index + 1))
		assert(vane.global_position == Vector2(4355 + 128 * index, 2528))
		assert(int(vane.get("stage_index")) == index)
		var dummy: Node2D = dummies.get_node("Practice%02d" % (index + 1))
		assert(dummy.global_position == Vector2(4135 + 120 * index, 2350))
		assert(dummy.is_in_group("training_dummies"))
	var prize: Node2D = town.get_node("Gameplay/TreasureChests/FletcherPerfectChest")
	assert(prize.position == Vector2(4375, 2880))
	assert(range_stand.get_node(range_stand.get("reward_chest_path")) == prize)
	var tree_positions: Dictionary = {}
	var trees: Array[Node] = town.get_node("Forest").get_children()
	for prop: Node in town.get_node("Gameplay").get_children():
		if prop.name.begins_with("TownPine") or prop.name == &"OathTree":
			trees.append(prop)
	for tree: Node2D in trees:
		assert(not tree_positions.has(tree.global_position), "Duplicate tree root")
		tree_positions[tree.global_position] = true
		var art_count: int = 0
		var collision_count: int = 0
		for child: Node in tree.get_children():
			if child is Sprite2D:
				art_count += 1
			elif child is CollisionShape2D:
				collision_count += 1
		assert(art_count == 1 and collision_count == 1, "Tree must have one canopy and one collision")
	for vane: Node2D in range_stand.get_children():
		var ray := PhysicsRayQueryParameters2D.create(range_stand.global_position, vane.global_position, 2)
		if not town.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			_fail("A new archery lane crosses solid scenery: " + str(vane.name))
			return
	for path in ["SpawnPoints/Default","SpawnPoints/From_moonwake_crypt","SpawnPoints/From_sanctum","Gameplay/RestShrines/TownEmber","Gameplay/Stashes/TownStash",portals_path + "/moonwake_crypt",portals_path + "/sanctum"]:
		if not town.has_node(path):
			_fail("Missing town landmark: "+path)
			return
	for prop in ["HearthBenchWest", "HearthBenchEast", "OathTree"]:
		var body := town.get_node("Gameplay/" + prop) as StaticBody2D
		var art := body.get_node("Art") as Sprite2D
		var dimensions := Vector2(420, 420) if prop == "OathTree" else Vector2(156, 72)
		var anchor := Vector2(-210, -365) if prop == "OathTree" else Vector2(-78, -46)
		if not art.texture.resource_path.ends_with(".png") or art.texture.get_size() * art.scale != dimensions or art.offset * art.scale != anchor or body.collision_layer != 2:
			_fail("Textured prop changed its canvas, anchor or collision layer: " + prop)
			return
	if not town.get_node("Gameplay/Stashes/TownStash").is_in_group("town_stash") or not get_nodes_in_group("enemy").is_empty():
		_fail("Chest missing interaction or town contains enemy")
		return
	for packed in [CRYPT,SANCTUM]:
		var room: Node2D = packed.instantiate()
		if not room.has_node("Gameplay/Portals/lanternhaven") or not room.has_node("SpawnPoints/From_lanternhaven") or room.get_node("Gameplay/Portals/lanternhaven").get("destination") != "lanternhaven":
			_fail("Missing reciprocal town route")
			return
		room.free()
	var inv: Node = INV.new()
	var item: GhostItemInstance = GhostItemGenerator.create(load("res://items/rosemirror_twinblade_v170.tres") as GhostItemData,193001,"rare")
	item.collector_locked = true
	var identity: Dictionary = item.cosmetic_snapshot()
	var stats: Dictionary = item.all_stats()
	inv.contents.append(item)
	inv.grid_positions.append(Vector2i.ZERO)
	var modal: Control = VAULT.new()
	root.add_child(modal)
	modal.call("open_vault",inv,item,-1,func() -> bool: return permitted)
	if not modal.get("deposit").disabled or modal.get("shown").size()!=1:
		_fail("Remote deposit was not blocked or backpack view missing")
		return
	modal.call("_store")
	if inv.contents.size()!=1 or not inv.vault.is_empty():
		_fail("Remote transfer mutated inventory")
		return
	permitted = true
	modal.call("refresh")
	if modal.get("deposit").disabled:
		_fail("Town deposit disabled")
		return
	# Simulate a blocked write; rollback must retain the very same instance.
	inv.save_block_reason = "synthetic failed write"
	if inv.vault_store(0) or inv.contents.size() != 1 or inv.contents[0] != item or not inv.vault.is_empty():
		_fail("Failed deposit did not roll back")
		return
	inv.save_block_reason = ""
	# Test backend without writing user saves; UI uses exactly these functions.
	if not inv.vault_store(0,false) or inv.vault[0]!=item or not inv.set_exhibition(item,0,false):
		_fail("Town store or exhibition reference failed")
		return
	modal.call("open_vault",inv,item,-1,func() -> bool: return permitted)
	if modal.get("shown").size()!=1 or modal.get("withdraw").disabled:
		_fail("Stored view or withdrawal missing")
		return
	permitted = false
	modal.call("_withdraw")
	if inv.vault.size()!=1 or not inv.contents.is_empty():
		_fail("Remote withdrawal mutated collection")
		return
	inv.save_block_reason = "synthetic failed write"
	if inv.vault_withdraw(0) or inv.vault.size() != 1 or inv.vault[0] != item or item.exhibition_slot != 0:
		_fail("Failed withdrawal did not restore display assignment")
		return
	inv.save_block_reason = ""
	if not inv.vault_withdraw(0,false) or inv.contents[0]!=item or item.cosmetic_snapshot()!=identity or item.all_stats()!=stats or not item.collector_locked or item.exhibition_slot!=-1:
		_fail("Transfer changed identity, protection or display")
		return
	# Let the vault's deferred frame alignment run before freeing its nodes.
	await process_frame
	modal.free()
	inv.free()
	town.free()
	print("v1.93 PASS: original town scene, reciprocal routes, physical stash, transfer access and item invariants")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
