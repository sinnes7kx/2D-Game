extends SceneTree
const CRITTER=preload("res://scripts/world_critter_v202.gd")
const SOUND=preload("res://scripts/world/room_soundscape.gd")
const ROAD=preload("res://scenes/rooms/westwood_road.tscn")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    assert(CRITTER.valid_art_size(Vector2(512,288)))
    assert(not CRITTER.valid_art_size(Vector2(512,192)))
    assert(CRITTER.art_region(2,5)==Rect2(128,192,128,96))
    assert(is_zero_approx(CRITTER.flight_height(0.0)))
    assert(is_equal_approx(CRITTER.flight_height(1.0),62.0))
    assert(CRITTER.flight_height(0.5)>0.0)
    assert(SOUND.woodland_cue_allowed("lanternhaven"))
    assert(SOUND.woodland_cue_allowed("westwood_road"))
    assert(not SOUND.woodland_cue_allowed("lanternhaven_east_house"))
    assert(SOUND.cue_stream("lanternhaven",0)==SOUND.BIRD_CUE)
    assert(SOUND.cue_stream("moonthorn_woods",0)==SOUND.WOODLAND_CUE)
    assert(SOUND.cue_stream("moonthorn_woods",1)==SOUND.BIRD_CUE)
    assert(SOUND.BIRD_CUE.get_length()>0.0 and SOUND.BIRD_CUE.get_length()<3.0)
    var road: Node2D=ROAD.instantiate()
    var wildlife: Node=road.get_node("Gameplay/V202Wildlife")
    assert(wildlife.get_child_count()==4)
    for animal in wildlife.get_children():
        assert(animal.get_script()==CRITTER)
        assert(animal.get("wander_radius")<=32.0)
        assert(animal.position.x>400.0 and animal.position.x<2550.0)
        assert(animal.position.y>700.0 and animal.position.y<950.0)
    road.free()
    print("PASS: bounded Westwood wildlife, raster atlas contract and sparse bird audio")
    quit(0)
