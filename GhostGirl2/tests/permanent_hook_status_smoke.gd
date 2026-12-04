extends SceneTree
const INVENTORY=preload("res://scripts/inventory.gd")
const FX=preload("res://scripts/combat/status_veil.gd")
const AUDIO=preload("res://scripts/atmosphere_settings_v278.gd")
const ROOM=preload("res://scripts/world/room_soundscape.gd")
class Fixture extends "res://scripts/inventory.gd":
    var writable: bool=true
    func _commit_inventory_edit() -> bool:
        return writable
func _initialize() -> void:
    call_deferred("_verify")
func _verify() -> void:
    var bag: Fixture=Fixture.new()
    var hook: GhostItemInstance=bag.get_equipped("hook")
    assert(hook!=null and hook.get_slot()=="hook" and hook.collector_locked)
    assert(bag.has_item("permanent_moonrose_hook") and bag.contents.is_empty())
    assert(not bag.unequip("hook") and not bag.can_drop(-1) and not bag.can_destroy(-1))
    assert(bag.generate_find(INVENTORY.PERMANENT_HOOK,1)==null)
    bag.iron_v340=0
    bag.ash_v340=0
    assert(is_equal_approx(bag.lantern_diameter(),600.0))
    bag.writable=false
    assert(not bag.upgrade_bound_tool("lantern"))
    assert(bag.lantern_rank==0 and bag.iron_v340==0 and bag.ash_v340==0)
    bag.writable=true
    assert(bag.upgrade_bound_tool("lantern") and bag.upgrade_bound_tool("hook"))
    assert(is_equal_approx(bag.lantern_diameter(),690.0))
    assert(is_equal_approx(bag.get_stat_total("hook_range_pct"),10.0))
    assert(bag.iron_v340==0 and bag.ash_v340==0)
    assert(not bag.upgrade_bound_tool("unknown"))
    assert(bag.can_upgrade_bound_tool("lantern"))
    bag.writable=false
    assert(not bag.select_hook_finish(2) and bag.hook_finish==0)
    bag.writable=true
    assert(bag.select_hook_finish(2) and bag.hook_finish==2)
    assert(bag.get_equipped("hook")==hook and bag.contents.is_empty())
    var saved: Dictionary=bag._build_save_data()
    var restored: Fixture=Fixture.new()
    assert(restored._restore_save_data(saved))
    assert(restored.hook_finish==2 and restored.get_equipped("hook").collector_locked)
    assert(restored.lantern_rank==1 and restored.hook_rank==1)
    saved.erase("bound_lantern_rank")
    saved.erase("bound_hook_rank")
    saved.erase("moonrose_hook_finish_v325")
    assert(restored._restore_save_data(saved) and restored.hook_finish==0)
    assert(restored.lantern_rank==0 and restored.hook_rank==0)
    assert(not restored.upgrade_bound_tool("unknown"))
    var flame: Node2D=preload("res://scripts/hearth_light_v242.gd").new()
    root.add_child(flame)
    flame.call("configure_dungeon_fire",bag,"test_flame",false,true)
    assert(not flame.call("is_flame_lit"))
    assert(flame.is_in_group("interactable") and not flame.is_in_group("arrow_fire_source_v272"))
    bag.writable=false
    assert(not flame.call("ignite_dungeon_fire") and not bag.has_collected("test_flame"))
    bag.writable=true
    assert(flame.call("ignite_dungeon_fire") and bag.has_collected("test_flame"))
    assert(not flame.is_in_group("interactable") and flame.is_in_group("arrow_fire_source_v272"))
    assert(not flame.call("ignite_dungeon_fire"))
    assert(restored._restore_save_data(bag._build_save_data()))
    flame.call("configure_dungeon_fire",restored,"test_flame",false,true)
    assert(flame.call("is_flame_lit"))
    flame.free()
    bag.free()
    restored.free()
    var actor: Node2D=Node2D.new()
    root.add_child(actor)
    for kind in FX.KINDS:
        assert(FX.show_timed(actor,kind,0.5))
    assert(not FX.show_timed(actor,"unknown",1.0))
    var veil: Node2D=actor.get_node(FX.NODE_NAME)
    veil.call("_process",0.15)
    for kind in FX.KINDS:
        assert(float(veil.get("levels")[kind])>0.0)
    for kind in FX.KINDS:
        var texture: Texture2D=FX.TEXTURES[kind]
        assert(texture!=null and texture.get_size()==Vector2(96,96))
        var sprites: Array=veil.get("layers")[kind]
        assert(sprites.size()>0)
        for sprite in sprites:
            assert(sprite is Sprite2D and sprite.texture!=null)
    veil.call("_process",1.0)
    for kind in FX.KINDS:
        assert(float(veil.get("levels")[kind])==0.0)
    for group in veil.get("layers").values():
        for sprite in group:
            assert(not sprite.visible)
    actor.free()
    var feedback: Script=preload("res://scripts/combat_response_v157.gd")
    for kind in ["evade","perfect_dodge","parry","perfect_parry","riposte","ready","release"]:
        var node: Node2D=feedback.new()
        node.set("kind",kind)
        root.add_child(node)
        node.call("_process",0.08)
        assert(node.get_child_count()>0)
        for sprite in node.get_children():
            assert(sprite is Sprite2D and sprite.texture!=null)
        node.free()
    AUDIO.ensure_loaded()
    var old: int=AUDIO.audio_preset
    AUDIO.audio_preset=3
    assert(is_equal_approx(AUDIO.audio_strength(),0.1) and ROOM.AMBIENCE_TRIM_DB==-8.0)
    AUDIO.audio_preset=old
    print("PASS: fixed hook ownership and finish rollback, legacy saves, status fade and quiet ambience")
    quit(0)
