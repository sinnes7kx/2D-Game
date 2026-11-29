extends SceneTree
const ROOM=preload("res://scenes/rooms/drowned_rose_reliquary.tscn")
const GALLERY=preload("res://scenes/rooms/crypt_gallery.tscn")
const INVENTORY=preload("res://scripts/inventory.gd")
const ART=preload("res://scripts/world/reliquary_painting.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")

class TestInventory:
	extends "res://scripts/inventory.gd"
	var allow_save: bool=true
	var writes: int=0
	func save_game() -> bool:
		writes+=1
		return allow_save

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var gallery: Node2D=GALLERY.instantiate() as Node2D
	assert(gallery.has_node("Gameplay/Portals/drowned_rose_reliquary"))
	assert(gallery.has_node("SpawnPoints/From_drowned_rose_reliquary"))
	gallery.free()
	var bag: TestInventory=TestInventory.new()
	var room: Node2D=ROOM.instantiate() as Node2D
	root.add_child(room)
	var painting: Sprite2D=room.get_node("PaintedRoom")
	assert(not room.has_node("Gameplay/Effects/WestWater") and not room.has_node("Gameplay/Effects/EastWater"))
	var mask: Image=ART.WATER_MASK.get_image()
	assert(mask!=null and not mask.is_empty())
	for point in [Vector2(75,387),Vector2(88,510),Vector2(1140,404),Vector2(1130,554)]:
		assert(mask.get_pixel(int(point.x/1200.0*mask.get_width()),int(point.y/675.0*mask.get_height())).r>0.9)
	for point in [Vector2(600,340),Vector2(300,300),Vector2(600,620),Vector2(1060,380),Vector2(136,460)]:
		assert(mask.get_pixel(int(point.x/1200.0*mask.get_width()),int(point.y/675.0*mask.get_height())).r<0.1)
	assert(ART.motion_strength(0.0,false)==0.0 and ART.motion_strength(1.0,false)==1.0)
	assert(is_equal_approx(ART.motion_strength(1.0,true),0.65))
	assert(ART.sheen_strength(PERF.Profile.HIGH)==1.0)
	assert(is_equal_approx(ART.sheen_strength(PERF.Profile.BALANCED),0.55))
	assert(ART.sheen_strength(PERF.Profile.LOW)==0.0)
	assert(painting.call("prepare_art")==ART.available())
	if ART.available():
		assert(Vector2i(painting.texture.get_size())==ART.ROOM_SIZE)
		var water: ShaderMaterial=painting.get("water_material") as ShaderMaterial
		assert(water!=null and water.shader==ART.WATER_SHADER)
		var point: Vector2=painting.to_global(painting.get_rect().get_center())
		painting.call("set_water_light",point,Color.GOLD,1.0)
		var uv: Vector2=water.get_shader_parameter("reflection_center")
		assert(uv.is_equal_approx(Vector2(0.5,0.5)))
		assert(is_equal_approx(float(water.get_shader_parameter("reflection_energy")),0.65))
		painting.call("set_water_light",point,Color.WHITE,0.0)
		assert(float(water.get_shader_parameter("reflection_energy"))==0.0)
	var outline: CollisionPolygon2D=room.get_node("Collisions/FloodedBalustradesAndWalls/WalkablePerimeter")
	assert(outline.build_mode==CollisionPolygon2D.BUILD_SEGMENTS)
	for path in ["SpawnPoints/Default","SpawnPoints/From_crypt_gallery","Gameplay/Portals/crypt_gallery","Gameplay/TreasureChests/WesternOffering","Gameplay/TreasureChests/ChapelCache","Gameplay/HookAnchors/WesternRose","Gameplay/HookAnchors/MoonRose","Gameplay/Enemies/NaveWraith","Gameplay/Enemies/EasternWraith"]:
		var node: Node2D=room.get_node(path)
		assert(Geometry2D.is_point_in_polygon(node.position,outline.polygon),path)
	var west: Node=room.get_node("Gameplay/HookAnchors/WesternRose")
	var moon: Node=room.get_node("Gameplay/HookAnchors/MoonRose")
	var gate: Node=room.get_node("Gameplay/ReliquaryGate")
	var chest: Node=room.get_node("Gameplay/TreasureChests/ChapelCache")
	west.restore_secret(bag)
	moon.restore_secret(bag)
	assert(not gate.open and not chest.is_in_group("interactable"))
	if ART.available():
		assert(gate.call("prepare_art"))
		assert(gate.get_node("GateArt").visible)
		assert(Vector2i(gate.get_node("GateArt").texture.get_size())==Vector2i(1060,354))
	await process_frame
	assert(not gate.get_node("CollisionShape2D").disabled)
	bag.allow_save=false
	west.on_hook_latched()
	assert(not west.activated and not bag.has_collected(west.discovery_id) and not gate.open)
	assert(bag.writes==1)
	bag.allow_save=true
	west.on_hook_latched()
	assert(west.activated and bag.has_collected(west.discovery_id) and not gate.open)
	west.on_hook_latched()
	assert(bag.writes==2)
	moon.on_hook_latched()
	assert(gate.open and chest.is_in_group("interactable") and bag.writes==3)
	assert(not gate.get_node("GateArt").visible)
	await process_frame
	assert(gate.get_node("CollisionShape2D").disabled)
	var snapshot: Dictionary=JSON.parse_string(JSON.stringify(bag._build_save_data()))
	var restored: TestInventory=TestInventory.new()
	assert(restored._restore_save_data(snapshot))
	room.free()
	room=ROOM.instantiate() as Node2D
	root.add_child(room)
	west=room.get_node("Gameplay/HookAnchors/WesternRose")
	moon=room.get_node("Gameplay/HookAnchors/MoonRose")
	west.restore_secret(restored)
	moon.restore_secret(restored)
	chest=room.get_node("Gameplay/TreasureChests/ChapelCache")
	assert(room.get_node("Gameplay/ReliquaryGate").open and chest.is_in_group("interactable"))
	var reward: GhostItemInstance=restored.claim_loot(chest.loot_data,chest.chest_id,chest.loot_seed,chest.guaranteed_quality,"drowned_rose_reliquary")
	assert(reward!=null and reward.quality=="rare")
	assert(restored.claim_loot(chest.loot_data,chest.chest_id,chest.loot_seed,chest.guaranteed_quality,"drowned_rose_reliquary")==null)
	room.free()
	bag.free()
	restored.free()
	await _verify_reverse_order()
	print("Drowned Rose: outline, route, two seals, save rollback, restored gate and one-time reward PASS")
	quit(0)

func _verify_reverse_order() -> void:
	var room: Node2D=ROOM.instantiate() as Node2D
	root.add_child(room)
	var bag: TestInventory=TestInventory.new()
	var west: Node=room.get_node("Gameplay/HookAnchors/WesternRose")
	var moon: Node=room.get_node("Gameplay/HookAnchors/MoonRose")
	var gate: Node=room.get_node("Gameplay/ReliquaryGate")
	west.restore_secret(bag)
	moon.restore_secret(bag)
	moon.on_hook_latched()
	assert(moon.activated and not gate.open)
	bag.allow_save=false
	west.on_hook_latched()
	assert(not west.activated and not gate.open and bag.has_collected(moon.discovery_id))
	assert(not bag.has_collected(west.discovery_id))
	bag.allow_save=true
	west.on_hook_latched()
	assert(gate.open and bag.writes==3)
	await process_frame
	assert(gate.get_node("CollisionShape2D").disabled)
	room.free()
	bag.free()
