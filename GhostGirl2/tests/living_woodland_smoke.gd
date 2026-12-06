extends SceneTree
const CRITTER=preload("res://scripts/world_critter_v202.gd")
const HARE=preload("res://scripts/world/hare_motion.gd")
const PHYSICAL=preload("res://scenes/chaos_hare.tscn")
const SOUND=preload("res://scripts/world/room_soundscape.gd")
const ROAD=preload("res://scenes/rooms/westwood_road.tscn")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    assert(CRITTER.valid_art_size(Vector2(512,288)))
    assert(not CRITTER.valid_art_size(Vector2(512,192)))
    assert(CRITTER.art_region(2,5)==Rect2(128,192,128,96))
    assert(CRITTER.SHARED_ART.get_size()==Vector2(96,144))
    var pose_image: Image=CRITTER.SHARED_ART.get_image()
    var regions: Array[Rect2]=[]
    for kind in ["crow","hare","fox","moth"]:
        regions.append(CRITTER.painted_region(kind))
    regions.append(CRITTER.painted_region("crow",true))
    for pose in regions:
        assert(pose.size==Vector2(48,48))
        var crop: Image=pose_image.get_region(Rect2i(pose))
        assert(crop.get_used_rect().has_area())
        assert(crop.get_pixel(0,0).a<0.1)
    assert(CRITTER.painted_region("crow")!=CRITTER.painted_region("crow",true))
    assert(not CRITTER.painted_region("missing").has_area())
    assert(is_zero_approx(CRITTER.flight_height(0.0)))
    assert(is_equal_approx(CRITTER.flight_height(1.0),62.0))
    assert(CRITTER.flight_height(0.5)>0.0)
    assert(SOUND.woodland_cue_allowed("lanternhaven"))
    assert(SOUND.woodland_cue_allowed("westwood_road"))
    assert(not SOUND.woodland_cue_allowed("lanternhaven_east_house"))
    # Current approved soundscape no longer uses BIRD_CUE. Do not revive
    # removed sounds merely to satisfy the older wildlife test.
    assert(SOUND.cue_stream("lanternhaven",0)==SOUND.WATER_CUE)
    assert(SOUND.cue_stream("moonthorn_woods",0)==SOUND.WOODLAND_CUE)
    assert(SOUND.cue_stream("moonthorn_woods",1)==SOUND.WOODLAND_CUE)
    assert(SOUND.WOODLAND_CUE.get_length()>0.0 and SOUND.WATER_CUE.get_length()>0.0)
    var road: Node2D=ROAD.instantiate()
    var wildlife: Node=road.get_node("Gameplay/V202Wildlife")
    assert(wildlife.get_child_count()==4)
    for animal in wildlife.get_children():
        assert(animal.get_script()==CRITTER)
        assert(animal.get("wander_radius")<=32.0)
        assert(animal.position.x>400.0 and animal.position.x<2550.0)
        assert(animal.position.y>700.0 and animal.position.y<950.0)
    road.free()
    # Deterministic behavior tests, with no dependency on real player input.
    for kind in ["crow", "hare", "fox", "moth"]:
        var animal: Node2D = CRITTER.new()
        animal.set("species", kind)
        animal.set("wander_radius", 32.0)
        animal.set("wander_speed", 1.0)
        root.add_child(animal)
        animal.set_process(false)
        animal.call("advance_behavior", 0.1, 0.0, Vector2.RIGHT)
        assert(animal.get("behavior") == "flee")
        assert(animal.position.x > 0.0)
        for i in range(50):
            animal.call("advance_behavior", 0.1, 0.0, Vector2.RIGHT)
            assert(animal.position.length() <= 32.001)
        if kind == "crow":
            assert(float(animal.get("flight")) > 0.95)
        animal.call("advance_behavior", 0.1, CRITTER.alert_radius(kind) + 10.0, Vector2.RIGHT)
        assert(animal.get("behavior") == "flee")
        for i in range(100):
            animal.call("advance_behavior", 0.1, INF, Vector2.ZERO)
        assert(animal.get("behavior") != "flee")
        assert(animal.position.length() <= 32.001)
        assert(is_zero_approx(float(animal.get("flight"))))
        animal.set("behavior", "rest")
        animal.set("behavior_left", 4.0)
        var at: Vector2 = animal.position
        animal.call("advance_behavior", 0.1, INF, Vector2.ZERO)
        assert(animal.position.is_equal_approx(at))
        animal.free()
    # All seven baked rows contain exactly eight distinct, nonempty poses.
    var atlas: Image = HARE.TEXTURE.get_image()
    if atlas.is_compressed():
        assert(atlas.decompress() == OK)
    assert(atlas.get_size() == Vector2i(512, 448))
    for row in range(7):
        var hashes: Array[int] = []
        for f in range(HARE.FRAMES):
            var cell: Image = atlas.get_region(Rect2i(HARE.frame_region(row, f)))
            assert(cell.get_used_rect().has_area())
            assert(cell.get_pixel(0, 0).a < 0.1)
            var digest: int = hash(cell.get_data())
            assert(not hashes.has(digest))
            hashes.append(digest)
        assert(hashes.size() == 8)
    assert(HARE.frame_region(HARE.Pose.RUN, 8) == HARE.frame_region(HARE.Pose.RUN, 0))
    assert(HARE.ground_pose(120.0, true, false, true) == HARE.Pose.RUN)
    assert(HARE.ground_pose(0.0, true, false, true) == HARE.Pose.ALERT)
    assert(HARE.rate(HARE.Pose.RUN, 145.0) > HARE.rate(HARE.Pose.HOP, 31.0))
    var physical := PHYSICAL.instantiate()
    assert(physical.get_node("Art").texture == HARE.TEXTURE)
    physical.free()
    var runner = CRITTER.new()
    runner.species = "hare"
    runner.wander_radius = 110.0
    runner.wander_speed = 1.0
    root.add_child(runner)
    runner.set_process(false)
    runner.advance_behavior(0.04, 0.0, Vector2.RIGHT)
    assert(runner.actual_speed == 0.0 and runner.hare_pose == HARE.Pose.ALERT)
    runner.advance_behavior(0.10, 0.0, Vector2.RIGHT)
    assert(runner.actual_speed > 65.0 and runner.hare_pose == HARE.Pose.RUN)
    runner.advance_behavior(0.10, 0.0, Vector2.RIGHT)
    assert(runner.actual_speed >= 140.0)
    for i in range(12):
        runner.advance_behavior(0.10, 0.0, Vector2.RIGHT)
    assert(runner.position.length() <= 110.001)
    assert(runner.actual_speed == 0.0 and runner.hare_pose == HARE.Pose.ALERT)
    runner.free()
    assert(CRITTER.pace("hare", "flee") >= 140.0)
    assert(CRITTER.pace("hare", "flee") > CRITTER.pace("hare", "roam"))
    assert(CRITTER.pace("fox", "forage") < CRITTER.pace("fox", "roam"))
    print("PASS: bounded Westwood wildlife, eight-frame hare atlas and current ambient cue contract")
    quit(0)
