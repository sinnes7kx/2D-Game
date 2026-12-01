extends SceneTree
## Isolated room and persistent multi-solution puzzle acceptance; no real saves.
const GAME = preload("res://scripts/game.gd")
const NEW_IDS: Array[String] = ["ebon_aqueduct", "ironroot_catacombs", "sable_archive", "vow_cistern"]
const EDGES: Array = [["ashglass_vault", "ebon_aqueduct"], ["ebon_aqueduct", "ironroot_catacombs"], ["ironroot_catacombs", "sable_archive"], ["sable_archive", "bellwether_court"], ["ironroot_catacombs", "vow_cistern"]]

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
    var artwork: Dictionary = {}
    var reward_ids: Dictionary = {}
    for id in ["ashglass_vault", "bellwether_court"] + NEW_IDS:
        assert(GAME.ROOMS.has(id) and GAME.ROOM_TITLES.has(id))
        var packed: PackedScene = load(GAME.ROOMS[id]) as PackedScene
        assert(packed != null)
        var room: Node2D = packed.instantiate() as Node2D
        assert(room != null)
        views[id] = room
        var art: Sprite2D = room.get_node("PaintedRoom") as Sprite2D
        assert(art.texture != null and not artwork.has(art.texture.resource_path))
        artwork[art.texture.resource_path] = true
        if id not in NEW_IDS:
            continue
        var size: Vector2 = art.get_meta("logical_room_size")
        assert(Vector2(art.texture.get_size()) * art.scale == size)
        assert(room.get_node("Collisions").get_child_count() >= 8)
        assert(room.get_node("Gameplay/Enemies").get_child_count() >= 4)
        assert(room.get_node("Gameplay/RestShrines").get_child_count() == 1)
        assert(room.get_node("Gameplay/StorySlabs").get_child_count() == 1)
        var coffer: Node = room.get_node("Gameplay/TreasureChests/Coffer")
        assert(coffer.get("loot_data") != null and coffer.get("guaranteed_quality") == "random")
        var coffer_id: String = str(coffer.get("chest_id"))
        assert(not reward_ids.has(coffer_id))
        reward_ids[coffer_id] = true
    for edge in EDGES:
        for pair in [edge, [edge[1], edge[0]]]:
            var source: Node2D = views[pair[0]]
            var destination: Node2D = views[pair[1]]
            var gate: Node2D = source.get_node("Gameplay/Portals/" + str(pair[1])) as Node2D
            assert(gate != null and gate.get("destination") == pair[1] and bool(gate.get("opened")))
            var arrival: Marker2D = destination.get_node("SpawnPoints/From_" + str(pair[0])) as Marker2D
            var return_gate: Node2D = destination.get_node("Gameplay/Portals/" + str(pair[0])) as Node2D
            assert(arrival != null and arrival.position.distance_to(return_gate.position) >= 180.0)
    assert(views["ashglass_vault"].has_node("Gameplay/Portals/bellwether_court"))
    assert(views["bellwether_court"].has_node("Gameplay/Portals/ashglass_vault"))
    for view in views.values():
        view.free()
    var inv: FixtureInventory = FixtureInventory.new()
    root.add_child(inv)
    for id in ["ironroot_catacombs", "vow_cistern"]:
        var packed: PackedScene = load(GAME.ROOMS[id]) as PackedScene
        var room: Node2D = packed.instantiate() as Node2D
        root.add_child(room)
        var puzzle: Node = room.get_node("Gameplay/V202WorldPuzzles/SealedRelic")
        var chest: Node2D = room.get_node("Gameplay/TreasureChests/Coffer") as Node2D
        puzzle.call("restore_from_inventory", inv)
        assert(not chest.visible and not chest.is_in_group("interactable"))
        inv.writable = false
        var element: int = 3 if id == "ironroot_catacombs" else 1
        assert(not bool(puzzle.call("on_elemental_arrow_hit", element, 0, false, false)))
        assert(not chest.visible and not inv.has_collected(id + "_secret"))
        inv.writable = true
        # The hook solution remains available with no special weapon or spell.
        for i in range(2 if id == "ironroot_catacombs" else 3):
            puzzle.call("on_hook_latched")
        assert(bool(puzzle.call("is_resolved")) and chest.visible and inv.has_collected(id + "_secret"))
        assert(inv.has_collected(id + "_secret_patient_hook"))
        room.free()
        var revisit: Node2D = packed.instantiate() as Node2D
        root.add_child(revisit)
        var restored: Node = revisit.get_node("Gameplay/V202WorldPuzzles/SealedRelic")
        var restored_chest: Node2D = revisit.get_node("Gameplay/TreasureChests/Coffer") as Node2D
        # Mimic the existing bind order for an already collected coffer.
        restored_chest.set("opened", true)
        restored_chest.remove_from_group("interactable")
        restored.call("restore_from_inventory", inv)
        assert(bool(restored.call("is_resolved")) and restored_chest.visible and not restored_chest.is_in_group("interactable"))
        revisit.free()
    inv.free()
    print("PASS: eastern depths scene registry, reciprocal exits, original art, optional secrets and save rollback")
    quit(0)
