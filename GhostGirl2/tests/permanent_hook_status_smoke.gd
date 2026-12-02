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
    bag.writable=false
    assert(not bag.select_hook_finish(2) and bag.hook_finish==0)
    bag.writable=true
    assert(bag.select_hook_finish(2) and bag.hook_finish==2)
    assert(bag.get_equipped("hook")==hook and bag.contents.is_empty())
    var saved: Dictionary=bag._build_save_data()
    var restored: Fixture=Fixture.new()
    assert(restored._restore_save_data(saved))
    assert(restored.hook_finish==2 and restored.get_equipped("hook").collector_locked)
    saved.erase("moonrose_hook_finish_v325")
    assert(restored._restore_save_data(saved) and restored.hook_finish==0)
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
    veil.call("_process",1.0)
    for kind in FX.KINDS:
        assert(float(veil.get("levels")[kind])==0.0)
    actor.free()
    AUDIO.ensure_loaded()
    var old: int=AUDIO.audio_preset
    AUDIO.audio_preset=3
    assert(is_equal_approx(AUDIO.audio_strength(),0.1) and ROOM.AMBIENCE_TRIM_DB==-8.0)
    AUDIO.audio_preset=old
    print("PASS: fixed hook ownership and finish rollback, legacy saves, status fade and quiet ambience")
    quit(0)
