extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")
const ROAD = preload("res://scenes/rooms/westwood_road.tscn")
const HEARTH = preload("res://scripts/hearth_light_v242.gd")
const PROP = preload("res://scripts/breakable_container_v241.gd")
const SOUNDSCAPE = preload("res://scripts/world/room_soundscape.gd")
const SCORE = preload("res://scripts/world/continuous_score_v315.gd")
const HOUSE_ROOMS = {
    "lanternhaven_east_house": preload("res://scenes/rooms/lanternhaven_east_house.tscn"),
    "lanternhaven_east_loft": preload("res://scenes/rooms/lanternhaven_east_loft.tscn"),
    "lanternhaven_east_cellar": preload("res://scenes/rooms/lanternhaven_east_cellar.tscn"),
}
const ROOM_MAP = preload("res://scripts/ui/room_minimap.gd")
func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var town: Node2D = TOWN.instantiate() as Node2D
    var road: Node2D = ROAD.instantiate() as Node2D
    # Inspect before entering tree; no enemies, saves, or player AI run.
    if town.get_node_or_null("Gameplay/Effects/GatheringHearth") == null or town.get_node_or_null("Collision/Fountain") == null:
        push_error("Hearth or preserved plaza collision missing")
        quit(1)
        return
    var west_gate: Node = town.get_node_or_null("Gameplay/Portals/westwood_road")
    if west_gate == null:
        west_gate = town.get_node_or_null("Portals/westwood_road")
    if west_gate == null or west_gate.get("destination") != "westwood_road" or road.get_node("Gameplay/Portals/lanternhaven").get("destination") != "lanternhaven":
        push_error("Westwood return route missing")
        quit(1)
        return
    _verify_east_house(town)
    _verify_home_interactions()
    for path in ["Gameplay/OathTree/Roots", "Gameplay/HearthBenchWest/SeatCollision", "Gameplay/HearthBenchEast/SeatCollision"]:
        if not town.get_node_or_null(path) is CollisionShape2D:
            push_error("Plaza landmark collision missing: " + path)
            quit(1)
            return
    if road.get_node_or_null("Gameplay/Effects/ForestMotes") == null:
        push_error("Forest ambience missing")
        quit(1)
        return
    var shrine: StaticBody2D = road.get_node("Gameplay/RoadsideShrine")
    var stonework: Sprite2D = shrine.get_node("Stonework")
    var footprint: CollisionPolygon2D = shrine.get_node("Footprint")
    assert(shrine.collision_layer == 2 and shrine.collision_mask == 0)
    assert(stonework.texture.get_size() == Vector2(768, 512))
    assert((stonework.get_rect().end * stonework.scale).is_equal_approx(Vector2(132, 0)))
    var travel_line_y: float = road.get_node("SpawnPoints/From_lanternhaven").position.y
    for point in footprint.polygon:
        assert(stonework.get_rect().has_point(point / stonework.scale))
        assert(shrine.position.y + point.y < travel_line_y - 100.0)
    var westwood_bed: AudioStreamWAV = SOUNDSCAPE.woodland_bed("westwood_road")
    assert(westwood_bed != null and westwood_bed.loop_mode == AudioStreamWAV.LOOP_FORWARD)
    assert(SOUNDSCAPE.woodland_bed("lanternhaven") == null)
    var trees: Node2D = road.get_node("Gameplay/FellableTrees")
    var tree_textures: Dictionary = {}
    for i in range(6):
        var tree: StaticBody2D = trees.get_node("Tree%d" % i)
        var texture: Texture2D = tree.get("painted_tree")
        assert(texture != null and tree.collision_layer == 2)
        assert(tree.get("fall_length") == 175.0 + 16.0 * (i % 3) and tree.get("durability") == 32.0)
        assert(tree.get_node("Trunk").shape.radius == 21.0)
        tree_textures[texture] = true
    assert(tree_textures.size() == 2)
    var lamp_positions: Array[Vector2] = [Vector2(2680,570),Vector2(1900,595),Vector2(1280,875),Vector2(410,615)]
    for i in range(lamp_positions.size()):
        var lantern: Node2D = road.get_node("Gameplay/Effects/RoadLantern%d" % i)
        var ironwork: Sprite2D = lantern.get_node("Ironwork")
        assert(lantern.position == lamp_positions[i] and lantern.get_script() == HEARTH)
        assert(ironwork.texture != null and ironwork.get_rect().has_point(-ironwork.position / ironwork.scale))
    var map: Control = ROOM_MAP.new()
    map.set("room_view", road)
    map.call("_rebuild_geometry")
    assert(map.get("world_bounds") == Rect2(0, 0, 3000, 1600))
    map.free()
    var town_positions: Array[Vector2] = [Vector2(460,1070),Vector2(530,1070),Vector2(1050,1560),Vector2(1120,1560),Vector2(2520,1460),Vector2(2585,1460)]
    for room in [town,road]:
        var containers: Node2D = room.get_node("Gameplay/BreakableContainers")
        if containers.get_child_count() != 6 or not containers.y_sort_enabled:
            push_error("Existing scenery props lost")
            quit(1)
            return
        var crates: int = 0
        var barrels: int = 0
        for i in range(6):
            var prop: StaticBody2D = containers.get_node("Prop%d" % i)
            var collider: CollisionShape2D = prop.get_node("Shape")
            assert(prop.get_script() == PROP and prop.collision_layer == 2 and prop.collision_mask == 0)
            assert(collider.shape is CircleShape2D and is_equal_approx(collider.shape.radius,24.0))
            assert(prop.get("prop_seed") == 241+i and prop.get("durability") == 8.0)
            if prop.get("kind") == "crate":
                crates += 1
            elif prop.get("kind") == "barrel":
                barrels += 1
            if room == town:
                assert(prop.position == town_positions[i])
        assert(crates == 3 and barrels == 3)
    for texture in [PROP.CRATE_ART, PROP.BARREL_ART]:
        var bounds: Rect2 = PROP.art_rect(texture)
        assert(is_zero_approx(bounds.get_center().x))
        assert(is_equal_approx(bounds.end.y,5.0))
        assert(bounds.size == texture.get_size()*0.5)
    town.free()
    road.free()
    var fire: Node2D=HEARTH.new()
    root.add_child(fire)
    assert(fire.get_child_count()==2)
    var halo: Sprite2D=fire.get_node("TexturedHalo")
    var flame: Sprite2D=fire.get_node("TexturedFlame")
    assert(halo.material is ShaderMaterial and flame.material is ShaderMaterial)
    assert(flame.texture==HEARTH.FLAME and HEARTH.FLAME.get_size()==Vector2(96,128))
    assert(fire.call("arrow_fire_center_v272")==Vector2(0,-32))
    assert(fire.is_in_group("arrow_fire_source_v272"))
    fire.set("kind","lantern")
    assert(fire.get_child_count()==2 and flame.texture==HEARTH.MOTE)
    assert(fire.call("arrow_fire_center_v272")==Vector2.ZERO)
    assert(not (flame.material as ShaderMaterial).get_shader_parameter("flame"))
    fire.free()
    print("v2.42 PASS: hearth, plaza collision, ambience, routes and scenery retained")
    quit(0)

func _verify_east_house(town: Node2D) -> void:
    var house_door: Node2D = town.get_node("Portals/lanternhaven_east_house")
    var wall: StaticBody2D = town.get_node("Collision/EastHouse")
    var footprint: CollisionShape2D = wall.get_node("Shape")
    var wall_bottom: float = wall.position.y + footprint.shape.get_rect().end.y
    assert(house_door.position.x == wall.position.x and house_door.position.y > wall_bottom)
    assert(town.get_node("SpawnPoints/From_lanternhaven_east_house").position.y > house_door.position.y)
    assert(house_door.get("opened") and not house_door.get("draw_portal_effect"))
    for key in HOUSE_ROOMS:
        var interior: Node2D = HOUSE_ROOMS[key].instantiate()
        var backdrop: Sprite2D = interior.get_node("PaintedRoom")
        var floor_boundary: CollisionPolygon2D = interior.get_node("Collisions/Walls/Boundary")
        assert(backdrop.texture.get_size() == Vector2(1200, 800))
        assert(floor_boundary.build_mode == CollisionPolygon2D.BUILD_SEGMENTS)
        assert(SCORE.track_for(key) == "town")
        for spawn in interior.get_node("SpawnPoints").get_children():
            assert(Geometry2D.is_point_in_polygon(spawn.position, floor_boundary.polygon))
            for decor in floor_boundary.get_parent().get_children():
                if decor != floor_boundary:
                    assert(not Geometry2D.is_point_in_polygon(spawn.position, decor.polygon))
        for exit_door in interior.get_node("Portals").get_children():
            var destination: String = exit_door.get("destination")
            assert(exit_door.get("opened") and not exit_door.get("draw_portal_effect"))
            if destination == "lanternhaven":
                assert(exit_door.get_parent().get_parent().name == "EastHouse")
                continue
            var neighbor: Node2D = HOUSE_ROOMS[destination].instantiate()
            assert(neighbor.has_node("Portals/" + key))
            assert(neighbor.has_node("SpawnPoints/From_" + key))
            neighbor.free()
        interior.free()

func _verify_home_interactions() -> void:
    var counts: Dictionary = {"lanternhaven_east_house": 3, "lanternhaven_east_loft": 3, "lanternhaven_east_cellar": 2}
    for key in counts:
        var interior: Node2D = HOUSE_ROOMS[key].instantiate()
        root.add_child(interior)
        var anchors: Node = interior.get_node("Gameplay/HomeInteractions")
        var boundary: CollisionPolygon2D = interior.get_node("Collisions/Walls/Boundary")
        assert(anchors.get_child_count() == counts[key])
        for anchor in anchors.get_children():
            assert(anchor.is_in_group("home_interaction") and anchor.is_in_group("interactable"))
            assert(str(anchor.call("prompt_text")).begins_with("E  "))
            assert(Geometry2D.is_point_in_polygon(anchor.position, boundary.polygon))
            for decor in boundary.get_parent().get_children():
                if decor != boundary:
                    assert(not Geometry2D.is_point_in_polygon(anchor.position, decor.polygon))
        if key == "lanternhaven_east_house":
            var hearth: Node2D = anchors.get_node("Hearth")
            var fireplace: Node2D = interior.get_node("Fireplace")
            assert(fireplace.visible and fireplace.is_in_group("arrow_fire_source_v272"))
            assert(hearth.call("prompt_text") == "E  DAMPEN FIRE")
            hearth.call("interact")
            assert(not fireplace.visible and not fireplace.is_in_group("arrow_fire_source_v272"))
            assert(hearth.call("prompt_text") == "E  LIGHT FIRE")
            hearth.call("interact")
            assert(fireplace.visible and fireplace.is_in_group("arrow_fire_source_v272"))
        elif key == "lanternhaven_east_loft":
            assert(anchors.get_node("Bed").get("action") == "rest")
        else:
            var stash: Node2D = interior.get_node("Gameplay/Stashes/PantryStorage")
            assert(stash.is_in_group("town_stash") and stash.is_in_group("interactable"))
            assert(not stash.get("show_chest"))
            assert(Geometry2D.is_point_in_polygon(stash.position, boundary.polygon))
            for decor in boundary.get_parent().get_children():
                if decor != boundary:
                    assert(not Geometry2D.is_point_in_polygon(stash.position, decor.polygon))
        interior.free()
