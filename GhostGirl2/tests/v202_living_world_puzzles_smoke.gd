extends SceneTree
## Two outdoor puzzle styles and the original, quiet ambient wildlife.
const WOODS = preload("res://scenes/rooms/moonthorn_woods.tscn")
const HOLLOW = preload("res://scenes/rooms/briar_hollow.tscn")
const BROOK = preload("res://scenes/rooms/weeping_brook.tscn")
class WorldInventory extends Node:
    var collected_pickups: Dictionary = {}
    var writable: bool = true
    func has_collected(id: String) -> bool:
        return bool(collected_pickups.get(id, false))
    func save_game() -> bool:
        return writable

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var wildlife = preload("res://scripts/world_critter_v202.gd")
    assert(wildlife.frame_columns(Vector2(1024,288))==8)
    assert(wildlife.frame_columns(Vector2(512,288))==4)
    assert(wildlife.frame_columns(Vector2(768,288))==0)
    assert(wildlife.art_region(2,7,8)==Rect2(896,192,128,96))
    assert(wildlife.art_region(2,7)==Rect2(384,192,128,96))
    assert(wildlife.playback_rate(1,8)==20.0 and wildlife.playback_rate(1,4)==8.0)
    var atlas: Texture2D = load("res://assets/world/wildlife/crow_motion.svg") as Texture2D
    assert(atlas!=null and atlas.get_size()==Vector2(1024,576))
    var raster: Image = atlas.get_image()
    var seen: Array[PackedByteArray] = []
    for row in range(6):
        for frame in range(8):
            var cell: Image = raster.get_region(Rect2i(frame*128,row*96,128,96))
            assert(cell.get_used_rect().has_area())
            var pixels: PackedByteArray = cell.get_data()
            assert(not seen.has(pixels))
            seen.append(pixels)
    assert(wildlife.crow_pose_row("flee",0.1,10.0)==3)
    assert(wildlife.crow_pose_row("flee",1.0,10.0)==4)
    assert(wildlife.crow_pose_row("return",0.2,0.0)==5)
    assert(wildlife.crow_pose_row("forage",1.0,0.0)==4)
    assert(wildlife.crow_frame(3,10.0,5.0)==7)
    assert(wildlife.crow_frame(4,0.4,0.0)==0)
    var fox_atlas: Texture2D = wildlife.optional_motion_atlas("fox",4)
    assert(fox_atlas!=null and fox_atlas.get_size()==Vector2(1024,384))
    assert(wildlife.optional_motion_atlas("fox",6)==null)
    var fox_raster: Image = fox_atlas.get_image()
    var fox_seen: Array[PackedByteArray] = []
    for row in range(4):
        for frame in range(8):
            var tile: Image = fox_raster.get_region(Rect2i(frame*128,row*96,128,96))
            assert(tile.get_used_rect().has_area())
            var pixels: PackedByteArray = tile.get_data()
            assert(not fox_seen.has(pixels))
            fox_seen.append(pixels)
    assert(wildlife.fox_pose_row("rest",0.0)==0)
    assert(wildlife.fox_pose_row("forage",0.0)==1)
    assert(wildlife.fox_pose_row("roam",10.0)==2)
    assert(wildlife.fox_pose_row("flee",40.0)==3)
    assert(wildlife.fox_frame(2,0.4,0.0)==0)
    # Each authored crow gathering is independent and non-interactive.
    for scene in [WOODS,HOLLOW,BROOK]:
        var sample: Node2D = scene.instantiate() as Node2D
        var birds: Array[Node2D] = []
        for animal in sample.get_node("Gameplay/V202Wildlife").get_children():
            if animal.get("species")=="crow":
                birds.append(animal)
        assert(birds.size()==(4 if scene==WOODS else (5 if scene==HOLLOW else 3)))
        var delays: Dictionary = {}
        for bird in birds:
            assert(not bird is CollisionObject2D)
            var delay: float = float(bird.get("crow_reaction_delay"))
            assert(not delays.has(delay))
            delays[delay]=true
            for other in birds:
                if bird!=other:
                    assert(bird.position.distance_to(other.position)>=36.0)
        sample.free()
    var delayed: Node2D = wildlife.new()
    delayed.species="crow"
    delayed.crow_reaction_delay=0.23
    delayed.advance_behavior(0.1,10.0,Vector2.RIGHT)
    assert(delayed.behavior!="flee" and delayed.flight==0.0)
    delayed.advance_behavior(0.15,10.0,Vector2.RIGHT)
    assert(delayed.behavior=="flee" and delayed.flight>0.0)
    delayed.free()
    # Keep authored world art, anchor positions/radii and reward identity.
    var hollow: Node2D = HOLLOW.instantiate() as Node2D
    var brook: Node2D = BROOK.instantiate() as Node2D
    assert(hollow.get_node("PaintedRoom").texture.resource_path == "res://assets/world/briar_hollow.png")
    assert(brook.get_node("PaintedRoom").texture.resource_path == "res://assets/world/weeping_brook.png")
    assert(brook.get_node("ForegroundFoliage").texture.resource_path == "res://assets/world/layers/weeping_brook_foreground.png")
    for room in [hollow, brook]:
        var anchors: Node = room.get_node("Gameplay/HookAnchors")
        assert(anchors.get_child_count() == (3 if room == hollow else 5))
        for anchor in anchors.get_children():
            var art: Texture2D = anchor.get("anchor_art")
            assert(art != null and art.get_size() == Vector2(144, 144))
            assert(art.resource_path.ends_with("briar_root_anchor.png" if room == hollow else "brook_moss_anchor.png"))
            assert(float(anchor.get("hover_radius")) == 29.0)
    var bell: Node2D = hollow.get_node("Gameplay/V202WorldPuzzles/ResonantBellstone")
    var bell_art: Texture2D = bell.get("puzzle_art")
    assert(bell_art.get_size() == Vector2(144, 176))
    assert(bell.position == Vector2(1780, 890) and bell.get("discovery_id") == "v202_briar_bellstone")
    for coffer in hollow.get_node("Gameplay/TreasureChests").get_children():
        var closed: Texture2D = coffer.get("closed_art")
        var opened: Texture2D = coffer.get("opened_art")
        assert(closed != null and opened != null and closed != opened)
        assert(closed.get_size() == Vector2(144, 144) and opened.get_size() == Vector2(144, 144))
    hollow.free()
    brook.free()
    for scene in [WOODS, HOLLOW, BROOK]:
        var room: Node2D = scene.instantiate() as Node2D
        root.add_child(room)
        var wildlife: Node = room.get_node_or_null("Gameplay/V202Wildlife")
        if wildlife == null or wildlife.get_child_count() < 3:
            _fail("Wilderness area missing low-cost ambient critters")
            return
        for critter in wildlife.get_children():
            if critter is CollisionObject2D or critter.is_in_group("enemies"):
                _fail("Ambient critter has enemy AI/collision or new loot")
                return
        room.free()
    # New optional region loop, with reciprocal exits and distinct art.
    var route: Array[String] = ["westwood_road", "willowfen_marsh", "hollow_bell_abbey", "starless_orchard", "moonthorn_woods"]
    var views: Dictionary = {}
    var art_paths: Dictionary = {}
    var cache_ids: Dictionary = {}
    for id in route:
        var packed: PackedScene = load("res://scenes/rooms/" + id + ".tscn") as PackedScene
        assert(packed != null)
        var view: Node2D = packed.instantiate() as Node2D
        views[id] = view
        var painting: Sprite2D = view.get_node("PaintedRoom") as Sprite2D
        assert(painting.texture != null and not art_paths.has(painting.texture.resource_path))
        art_paths[painting.texture.resource_path] = true
        if id in ["willowfen_marsh", "hollow_bell_abbey", "starless_orchard"]:
            var size: Vector2 = painting.get_meta("logical_room_size")
            assert(size.x >= 3000.0 and size.y >= 2200.0)
            assert(Vector2(painting.texture.get_size()) * painting.scale == size)
            assert(view.get_node("Collisions").get_child_count() >= 8)
            assert(view.get_node("Gameplay/Enemies").get_child_count() in [3, 4, 5])
            assert(view.get_node("Gameplay/V202Wildlife").get_child_count() >= 3)
            assert(view.get_node("Gameplay/RestShrines").get_child_count() == 1)
            assert(view.get_node("Gameplay/StorySlabs").get_child_count() == 1)
            var coffer: Node = view.get_node("Gameplay/TreasureChests/HiddenCoffer")
            assert(coffer.get("loot_data") != null and coffer.get("guaranteed_quality") == "random")
            assert(not cache_ids.has(coffer.get("chest_id")))
            cache_ids[coffer.get("chest_id")] = true
    for i in range(route.size() - 1):
        for edge in [[route[i], route[i + 1]], [route[i + 1], route[i]]]:
            var source: Node2D = views[edge[0]]
            var destination: Node2D = views[edge[1]]
            var gate: Node = source.get_node("Gameplay/Portals/" + str(edge[1]))
            assert(gate.get("destination") == edge[1] and bool(gate.get("opened")))
            var arrival: Marker2D = destination.get_node("SpawnPoints/From_" + str(edge[0])) as Marker2D
            assert(arrival != null)
            var return_gate: Node2D = destination.get_node("Gameplay/Portals/" + str(edge[0])) as Node2D
            assert(arrival.position.distance_to(return_gate.position) >= 120.0)
    assert(views["westwood_road"].has_node("Gameplay/Portals/moonthorn_woods"))
    assert(views["moonthorn_woods"].has_node("Gameplay/Portals/westwood_road"))
    for view in views.values():
        view.free()
    var inventory: WorldInventory = WorldInventory.new()
    root.add_child(inventory)
    for scene in [WOODS, HOLLOW]:
        var room: Node2D = scene.instantiate() as Node2D
        root.add_child(room)
        var path: String = "Gameplay/V202WorldPuzzles/MoonrootKnot" if scene == WOODS else "Gameplay/V202WorldPuzzles/ResonantBellstone"
        var device: Node = room.get_node(path)
        var chest: Node2D = device.get_node_or_null(device.get("reward_chest_path")) as Node2D
        device.call("restore_from_inventory", inventory)
        if device.call("is_resolved") or chest == null or chest.visible:
            _fail("Unsolved world puzzle leaked a prize")
            return
        if scene == WOODS:
            if not bool(device.call("on_elemental_arrow_hit", 1, 0, false, false)):
                _fail("Root knot cannot be resolved by fire")
                return
        else:
            if not bool(device.call("on_elemental_arrow_hit", 3, 0, false, false)):
                _fail("Bellstone cannot be resolved by light")
                return
        if not bool(device.call("is_resolved")) or not chest.visible:
            _fail("World puzzle reward did not unlock")
            return
        room.free()
    var flags: Dictionary = inventory.collected_pickups.duplicate(true)
    if flags.size() < 4:
        _fail("Puzzle completion and solution identity flags missing")
        return
    var rollback_room: Node2D = WOODS.instantiate() as Node2D
    root.add_child(rollback_room)
    var fail_inv: WorldInventory = WorldInventory.new()
    fail_inv.writable = false
    root.add_child(fail_inv)
    var failed: Node = rollback_room.get_node("Gameplay/V202WorldPuzzles/MoonrootKnot")
    failed.call("restore_from_inventory", fail_inv)
    if bool(failed.call("on_grasping_roses")) or failed.call("is_resolved") or not fail_inv.collected_pickups.is_empty():
        _fail("World puzzle failed to roll back a denied save")
        return
    rollback_room.free()
    fail_inv.free()
    inventory.free()
    print("v2.02 PASS: original non-combat critters, two multi-solution puzzle styles, persistent caches and rollback")
    quit(0)

func _fail(reason: String) -> void:
    push_error(reason)
    quit(1)
