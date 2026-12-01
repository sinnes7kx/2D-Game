extends SceneTree
const PROP = preload("res://scripts/breakable_container_v241.gd")
const AUDIO = preload("res://scripts/combat_juice_v194.gd")
const DURABILITY = {"crate": 8.0, "barrel": 8.0, "rubble": 14.0, "urn": 5.0, "bottle": 2.0}
const ROOMS = [
    preload("res://scenes/rooms/moonthorn_woods.tscn"),
    preload("res://scenes/rooms/briar_hollow.tscn"),
    preload("res://scenes/rooms/reliquary_path.tscn"),
    preload("res://scenes/rooms/blackbrick_court.tscn"),
]

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var seeds: Dictionary = {}
    for packed in ROOMS:
        var room: Node2D = packed.instantiate() as Node2D
        var props: Node2D = room.get_node("Gameplay/BreakableContainers")
        assert(props.y_sort_enabled and props.get_child_count() == 10)
        var counts := {"crate": 0, "barrel": 0, "rubble": 0, "urn": 0, "bottle": 0}
        for prop in props.get_children():
            assert(prop.get_script() == PROP)
            assert(prop.collision_layer == 2 and prop.collision_mask == 0)
            var kind: String = prop.get("kind")
            assert(prop.get_node("Shape").shape.radius == (15.0 if kind in ["urn", "bottle"] else 24.0))
            counts[kind] += 1
            assert(prop.get("durability") == DURABILITY[kind])
            assert(not seeds.has(prop.get("prop_seed")))
            seeds[prop.get("prop_seed")] = true
            for spawn in room.get_node("SpawnPoints").get_children():
                assert(prop.position.distance_to(spawn.position) >= 115.0)
            for door in room.get_node("Gameplay/Portals").get_children():
                assert(prop.position.distance_to(door.position) >= 115.0)
        assert(counts == {"crate": 2, "barrel": 2, "rubble": 2, "urn": 2, "bottle": 2})
        room.free()
    assert(seeds.size() == 40)
    var ceramic: AudioStreamWAV = AUDIO._render("ceramic_shatter")
    var glass: AudioStreamWAV = AUDIO._render("glass_shatter")
    assert(ceramic.data.size() > 0 and glass.data.size() > ceramic.data.size())
    assert(ceramic.mix_rate == AUDIO.RATE and glass.mix_rate == AUDIO.RATE)
    var fixture := Node2D.new()
    root.add_child(fixture)
    for kind in DURABILITY:
        var prop: StaticBody2D = PROP.new()
        prop.set("kind", kind)
        prop.set("durability", DURABILITY[kind])
        prop.collision_layer = 2
        prop.collision_mask = 0
        fixture.add_child(prop)
        assert(prop.is_in_group("breakable_cover") and prop.is_in_group("hook_switch"))
        assert(not prop.is_physics_processing())
        assert(prop.get_meta("arrow_impact_material") == ("wood" if kind in ["crate", "barrel"] else "stone"))
        if kind == "urn":
            assert(prop.call("debris_kind") == "ceramic" and prop.call("break_cue") == "ceramic_shatter")
        elif kind == "bottle":
            assert(prop.call("debris_kind") == "glass" and prop.call("break_cue") == "glass_shatter")
        prop.call("receive_damage", 0.0)
        assert(not prop.get("broken"))
        prop.call("receive_damage", 1.0)
        assert(not prop.get("broken"))
        prop.call("ignite_from_environment")
        if kind not in ["crate", "barrel"]:
            assert(not prop.get("broken") and prop.get("health") == DURABILITY[kind] - 1.0)
            prop.call("on_hook_latched")
        assert(prop.get("broken") and prop.get("activated"))
        assert(not prop.is_in_group("hook_switch") and not prop.is_in_group("breakable_cover"))
        assert(not prop.is_in_group("breakable_container"))
        var remaining: float = prop.get("health")
        prop.call("receive_damage", 999.0)
        assert(prop.get("health") == remaining)
        await process_frame
        assert(prop.collision_layer == 0)
        prop.call("_physics_process", 1.0)
        assert(prop.is_queued_for_deletion())
        await process_frame
    fixture.free()
    print("PASS: 40 exploration props, material behavior, collision release and one-time break")
    quit(0)
