extends SceneTree
const HEAD = preload("res://scripts/head_cosmetics_v202.gd")
const SURFACE = preload("res://scripts/weapon_surface_v190.gd")
const GAME = preload("res://scripts/game.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var ids: Array[String] = ["thornrose_bow", "moonveil_bow", "blackthorn_bow_v234", "reliquary_silver_bow_v234"]
    var styles: Array[String] = ["thornrose", "moonveil", "thornrose", "moonveil"]
    for i in range(ids.size()):
        var definition: GhostItemData = load("res://items/" + ids[i] + ".tres") as GhostItemData
        if definition == null or definition.icon == null or definition.weapon_style != "bow":
            _fail("Bow definition or icon missing")
            return
        var item: GhostItemInstance = GhostItemGenerator.create(definition, 1234, "rare")
        if item.bow_art_style() != styles[i]:
            _fail("Bow base mapped to incorrect painted rig")
            return
        var palette: Array[Color] = SURFACE.bow_pigment(item, item.collector_appearance())
        if palette.size() != item.bow_limb_gradient_colors().size():
            _fail("Material variant lost its seeded gradient")
            return
    var game: Node = GAME.new()
    var original: GhostItemData = load("res://items/dusk_needle.tres") as GhostItemData
    var seen: Dictionary = {}
    # The elemental lane added in #230 expands this deterministic pool.
    # Enumerate a full combined period, not the old 24-roll sample.
    for i in range(1, 2311):
        var found: GhostItemData = game.call("_roll_sword_drop", original, i * 23) as GhostItemData
        if found != null and found.weapon_style == "bow":
            seen[str(found.item_id)] = true
    var expected: Array[String]=["thornrose_bow","moonveil_bow","blackthorn_bow_v234","reliquary_silver_bow_v234","mourning_yew_bow_v238","vesper_recurve_bow_v238","frostveil_bow_v277","winterthorn_bow","cinder_yew_bow","dawnlace_bow"]
    for id in expected:
        if not seen.has(id):
            _fail("Bow missing from the expanded drop lane: "+id)
            return
    assert(seen.size()==expected.size())
    var old_halo: GhostItemData=game.call("_roll_sword_drop",original,113) as GhostItemData
    var new_halo: GhostItemData=game.call("_roll_sword_drop",original,226) as GhostItemData
    assert(old_halo.item_id=="v202_crescent_halo" and old_halo.equip_slot=="wings")
    assert(new_halo.item_id=="quiet_orbit_halo" and new_halo.equip_slot=="trinket")
    var halo: GhostItemInstance=GhostItemGenerator.create(new_halo,234226,"unique")
    assert(HEAD.is_halo_item(halo) and halo.display_name()=="The Quiet Orbit")
    var trinket: GhostItemInstance=GhostItemGenerator.create(preload("res://items/mourning_locket.tres"),234227,"rare")
    assert(not HEAD.is_halo_item(trinket))
    var inv: Node=preload("res://scripts/inventory.gd").new()
    var saved: Dictionary=inv._serialize_item(halo,Vector2i.ZERO)
    var recovered: GhostItemInstance=inv._deserialize_item(saved)
    assert(recovered!=null and recovered.get_slot()=="trinket" and recovered.cosmetic_uid==halo.cosmetic_uid)
    inv.free()
    game.free()
    for face in ["front", "back", "left", "right"]:
        if HEAD.body_halo_center(null, face, false) != HEAD.halo_center(face, "idle_" + face, 0, false):
            _fail("Halo particle and head centers disagree")
            return
    var source: String = FileAccess.get_file_as_string("res://scripts/equipment_visuals.gd")
    var refresh: String = source.get_slice("func refresh() -> void:", 1).get_slice("\nfunc ", 0)
    if refresh.find("var amulet: GhostItemInstance") < 0 or refresh.find("var amulet: GhostItemInstance") > refresh.find("_rebuild_ambient_sources(feather, amulet,"):
        _fail("Missing refresh amulet declaration")
        return
    print("v2.34 PASS: four bow base mappings, loot lane, seeded pigment and shared halo anchors")
    quit(0)

func _fail(reason: String) -> void:
    push_error(reason)
    quit(1)
