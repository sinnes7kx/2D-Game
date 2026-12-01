extends SceneTree
## Connected garden loop, non-combat hub, real shallow water and optional persistent secrets.
const GAME = preload("res://scripts/game.gd")
const NEW_IDS: Array[String] = ["veiled_rose_gardens", "silverglass_conservatory", "thornwake_cemetery", "moonlace_terrace"]
const EDGES: Array = [["garden_arbor", "veiled_rose_gardens"], ["veiled_rose_gardens", "silverglass_conservatory"], ["veiled_rose_gardens", "thornwake_cemetery"], ["silverglass_conservatory", "moonlace_terrace"], ["thornwake_cemetery", "moonlace_terrace"], ["moonlace_terrace", "weeping_brook"]]

class FixtureInventory extends Node:
    var collected_pickups: Dictionary = {}
    var writable: bool = true
    func has_collected(id: String) -> bool:
        return bool(collected_pickups.get(id, false))
    func save_game() -> bool:
        return writable

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var views: Dictionary = {}
    var art_paths: Dictionary = {}
    var chest_ids: Dictionary = {}
    for id in ["garden_arbor", "weeping_brook"] + NEW_IDS:
        assert(GAME.ROOMS.has(id) and GAME.ROOM_TITLES.has(id))
        var packed: PackedScene = load(GAME.ROOMS[id]) as PackedScene
        assert(packed != null)
        var room: Node2D = packed.instantiate() as Node2D
        assert(room != null)
        views[id] = room
        var art: Sprite2D = room.get_node("PaintedRoom") as Sprite2D
        assert(art.texture != null and not art_paths.has(art.texture.resource_path))
        art_paths[art.texture.resource_path] = true
        if id not in NEW_IDS:
            continue
        var size: Vector2 = art.get_meta("logical_room_size")
        assert(Vector2(art.texture.get_size()) * art.scale == size)
        assert(room.get_node("Collisions").get_child_count() >= 9)
        assert(room.get_node("Gameplay/RestShrines").get_child_count() == 1)
        assert(room.get_node("Gameplay/StorySlabs").get_child_count() >= 1)
        if id == "veiled_rose_gardens":
            assert(room.get_node("Gameplay/Enemies").get_child_count() == 0)
            assert(room.get_node("Gameplay/TreasureChests").get_child_count() == 0)
        else:
            assert(room.get_node("Gameplay/Enemies").get_child_count() >= 3)
            var coffer: Node = room.get_node("Gameplay/TreasureChests/Coffer")
            assert(coffer.get("loot_data") != null and coffer.get("guaranteed_quality") == "random")
            var key: String = str(coffer.get("chest_id"))
            assert(not chest_ids.has(key))
            chest_ids[key] = true
    for edge in EDGES:
        for pair in [edge, [edge[1], edge[0]]]:
            var source: Node2D = views[pair[0]]
            var destination: Node2D = views[pair[1]]
            var gate: Node2D = source.get_node("Gameplay/Portals/" + str(pair[1])) as Node2D
            assert(gate != null and gate.get("destination") == pair[1] and bool(gate.get("opened")))
            var arrival: Marker2D = destination.get_node("SpawnPoints/From_" + str(pair[0])) as Marker2D
            var return_gate: Node2D = destination.get_node("Gameplay/Portals/" + str(pair[0])) as Node2D
            assert(arrival != null and arrival.position.distance_to(return_gate.position) >= 180.0)
    assert(views["garden_arbor"].has_node("Gameplay/Portals/moonthorn_woods"))
    assert(views["weeping_brook"].has_node("Gameplay/Portals/garden_bridge"))
    for view in views.values():
        view.free()
    var inv: FixtureInventory = FixtureInventory.new()
    root.add_child(inv)
    for id in ["silverglass_conservatory", "moonlace_terrace"]:
        var packed: PackedScene = load(GAME.ROOMS[id]) as PackedScene
        var room: Node2D = packed.instantiate() as Node2D
        root.add_child(room)
        var pools: Node = room.get_node("Gameplay/WaterBodies")
        assert(pools.get_child_count() == (2 if id == "silverglass_conservatory" else 1))
        for pool in pools.get_children():
            var center: Vector2 = pool.global_position
            assert(bool(pool.call("contains_world_point", center)))
            assert(is_equal_approx(float(pool.call("movement_multiplier_at", center)), 0.84))
            assert(not bool(pool.call("can_cast_to", center)))
            assert(bool(pool.call("freeze_arrow_segment", center - Vector2(180, 0), center + Vector2(180, 0), 2.0)))
            assert(is_equal_approx(float(pool.call("movement_multiplier_at", center)), 1.0))
            pool.call("_process", 3.0)
            assert(is_equal_approx(float(pool.call("movement_multiplier_at", center)), 0.84))
            assert(pool.get("ice_patches").is_empty())
        room.free()
    for id in ["thornwake_cemetery", "moonlace_terrace"]:
        var packed: PackedScene = load(GAME.ROOMS[id]) as PackedScene
        var room: Node2D = packed.instantiate() as Node2D
        root.add_child(room)
        var puzzle: Node = room.get_node("Gameplay/V202WorldPuzzles/SealedRelic")
        var coffer: Node2D = room.get_node("Gameplay/TreasureChests/Coffer") as Node2D
        puzzle.call("restore_from_inventory", inv)
        assert(not coffer.visible and not coffer.is_in_group("interactable"))
        inv.writable = false
        var element: int = 1 if id == "thornwake_cemetery" else 3
        assert(not bool(puzzle.call("on_elemental_arrow_hit", element, 0, false, false)))
        assert(not coffer.visible and not inv.has_collected(id + "_secret"))
        inv.writable = true
        for i in range(3 if id == "thornwake_cemetery" else 2):
            puzzle.call("on_hook_latched")
        assert(bool(puzzle.call("is_resolved")) and coffer.visible and inv.has_collected(id + "_secret"))
        room.free()
    inv.free()
    print("PASS: branching garden district, safe hub, frost pools, reciprocal exits and persistent secrets")
    quit(0)
