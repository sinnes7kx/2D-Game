extends SceneTree
## M0 next roadmap slice: exact owned item survives rejected disk writes and
## vault/display moves. Synthetic in-memory inventory; no private saves.
const INVENTORY = preload("res://scripts/inventory.gd")

# In-memory save sink: capture precisely what would be written, without
# opening or altering the real player's save.
class ClaimInventory:
    extends "res://scripts/inventory.gd"
    var writes: int=0
    var accept_write: bool=false
    var attempted: Dictionary={}
    func save_game() -> bool:
        writes+=1
        attempted=_build_save_data()
        return accept_write

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var inv: Node = INVENTORY.new()
    var template: GhostItemData = load("res://items/gloamrose_dual_swords_v174.tres") as GhostItemData
    var item: GhostItemInstance = GhostItemGenerator.create(template, 200911, "rare")
    item.cosmetic_uid = "c6b8cfd579a1e0c229fe843b71f609ad"
    item.gradient_version = 2
    item.collector_favorite = true
    item.collector_locked = true
    if not item.save_cosmetic_look():
        _fail("Could not save a protected cosmetic favorite")
        return
    inv.contents.append(item)
    inv.grid_positions.append(Vector2i(0, 0))
    inv.equipment["sword"] = -1
    var original: Dictionary = inv._build_save_data()
    var appearance: Dictionary = item.cosmetic_snapshot()
    var stats: Dictionary = item.all_stats()
    var saved_seed: int = item.item_seed
    var saved_uid: String = item.cosmetic_uid
    inv.save_block_reason = "fixture: disk unavailable"
    if inv.vault_store(0, true) or inv.contents.size() != 1 or not inv.vault.is_empty() or inv.contents[0] != item:
        _fail("Rejected deposit removed or duplicated the owned item")
        return
    if inv._build_save_data() != original:
        _fail("Rejected deposit mutated collection identity")
        return
    inv.save_block_reason = ""
    if not inv.vault_store(0, false):
        _fail("Cannot deposit protected, unequipped item")
        return
    if not inv.set_exhibition(item, 2, false) or inv.exhibition_item(2) != item:
        _fail("Exhibition lost exact vault instance")
        return
    var vaulted: Dictionary = inv._build_save_data()
    inv.save_block_reason = "fixture: disk unavailable"
    if inv.vault_withdraw(0, true) or inv.vault.size() != 1 or not inv.contents.is_empty():
        _fail("Failed withdrawal lost or cloned the vault item")
        return
    if inv._build_save_data() != vaulted or inv.exhibition_item(2) != item:
        _fail("Withdrawal rollback dropped exhibition assignment or item rolls")
        return
    inv.save_block_reason = ""
    if not inv.vault_withdraw(0, false):
        _fail("Vault withdrawal did not succeed after save access restored")
        return
    if inv.contents.size() != 1 or not inv.vault.is_empty() or inv.contents[0] != item or item.exhibition_slot != -1:
        _fail("Withdrawn item identity or exhibition cleanup incorrect")
        return
    if item.item_seed != saved_seed or item.cosmetic_uid != saved_uid or item.all_stats() != stats or item.cosmetic_snapshot() != appearance or not item.collector_favorite or not item.collector_locked:
        _fail("Vault roundtrip changed favorite/protection/seed/stats/appearance")
        return
    var encoded: Dictionary = JSON.parse_string(JSON.stringify(inv._build_save_data())) as Dictionary
    var recovered: Node = INVENTORY.new()
    if not recovered._restore_save_data(encoded) or recovered.contents.size() != 1 or recovered.contents[0].gradient_version != 2:
        _fail("Versioned dark appearance failed inventory reload")
        return
    var carried: GhostItemInstance = recovered.contents[0]
    if carried.cosmetic_snapshot() != appearance or carried.item_seed != saved_seed or carried.all_stats() != stats or not carried.collector_locked or not carried.collector_favorite:
        _fail("Reload altered collectible identity")
        return
    recovered.free()
    inv.free()
    _verify_reward_claims(template)
    _verify_full_pack(template)
    _verify_removal_and_socket(template)
    print("v2.00 M0 PASS: deposit/withdraw rollback, exhibition, seed, look, stats and protected vault roundtrip")
    quit(0)

func _verify_reward_claims(template: GhostItemData) -> void:
    var bag: ClaimInventory=ClaimInventory.new()
    var events: Array[String]=[]
    bag.contents_changed.connect(func(): events.append("contents"))
    bag.equipment_changed.connect(func(): events.append("equipment"))
    var before: Dictionary=bag._build_save_data()
    assert(bag.claim_loot(template,"chest_test",41329,"rare","moonthorn_woods")==null)
    assert(bag.writes==1 and bag.attempted["items"].size()==1)
    assert(bag.attempted["collected"].has("chest_test"))
    assert(bag._build_save_data()==before and events.is_empty())
    assert(bag.last_add_failure.begins_with("SAVE UNAVAILABLE"))
    bag.accept_write=true
    var reward: GhostItemInstance=bag.claim_loot(template,"chest_test",41329,"rare","moonthorn_woods")
    assert(reward!=null and bag.writes==2 and bag.has_collected("chest_test"))
    assert(events==["contents","equipment"] and bag.contents[0]==reward)
    assert(bag.attempted["items"].size()==1 and bag.attempted["collected"].has("chest_test"))
    assert(bag.claim_loot(template,"chest_test",41329,"rare","moonthorn_woods")==null and bag.writes==2)
    assert(bag.claim_loot(template,"",41329,"rare","moonthorn_woods")==null and bag.writes==2)
    assert(bag.add_existing_item(reward)==null and bag.writes==2)
    var sample: GhostItemInstance=bag.generate_find(template,52421,"rare","moonthorn_woods")
    var prior: Dictionary=bag._build_save_data()
    var sample_record: Dictionary=bag._serialize_item(sample,Vector2i(-1,-1))
    bag.accept_write=false
    assert(bag.add_existing_item(sample)==null and bag.writes==3)
    assert(bag._build_save_data()==prior and bag._serialize_item(sample,Vector2i(-1,-1))==sample_record)
    assert(events.size()==2)
    bag.accept_write=true
    assert(bag.add_existing_item(sample)==sample and bag.writes==4 and events.size()==4)
    var saved: Dictionary=JSON.parse_string(JSON.stringify(bag.attempted))
    var restored: Node=INVENTORY.new()
    assert(restored._restore_save_data(saved) and restored.has_collected("chest_test"))
    assert(restored.contents.size()==2 and restored.contents[1].cosmetic_uid==sample.cosmetic_uid)
    assert(restored.contents[1].all_stats()==sample.all_stats())
    restored.free()
    bag.free()

func _verify_full_pack(template: GhostItemData) -> void:
    var bag: ClaimInventory=ClaimInventory.new()
    bag.accept_write=true
    var gem: GhostItemData=preload("res://items/moon_gem.tres")
    for row in range(INVENTORY.GRID_ROWS*INVENTORY.GRID_PAGES):
        for col in range(INVENTORY.GRID_COLUMNS):
            var item: GhostItemInstance=GhostItemGenerator.create(gem,100+row*INVENTORY.GRID_COLUMNS+col,"normal")
            assert(bag.get_item_size(item)==Vector2i.ONE)
            bag.contents.append(item)
            bag.grid_positions.append(Vector2i(col,row))
    var before: Dictionary=bag._build_save_data()
    assert(bag.claim_loot(template,"full_test",821,"rare")==null)
    assert(bag.writes==0 and not bag.has_collected("full_test"))
    assert(bag.last_add_failure.begins_with("NO FITTING SPACE"))
    assert(bag._build_save_data()==before)
    bag.free()

func _verify_removal_and_socket(template: GhostItemData) -> void:
    var bag: ClaimInventory=ClaimInventory.new()
    var gem: GhostItemInstance=GhostItemGenerator.create(preload("res://items/moon_gem.tres"),501,"normal")
    var gear: GhostItemInstance=bag.generate_find(template,502,"rare","moonthorn_woods")
    gear.sockets=1
    gear.socketed.clear()
    bag.contents.assign([gem,gear])
    bag.grid_positions.assign([Vector2i.ZERO,Vector2i(2,0)])
    bag.equipment["sword"]=1
    var before: Dictionary=bag._build_save_data()
    var events: Array[String]=[]
    bag.contents_changed.connect(func(): events.append("contents"))
    bag.equipment_changed.connect(func(): events.append("equipment"))
    assert(not bag.destroy_item_at(0))
    assert(bag.take_item_at(1)==null)
    assert(not bag.socket_at(1,0))
    assert(bag.writes==3 and bag._build_save_data()==before and events.is_empty())
    assert(bag.get_equipped("sword")==gear and bag.contents[0]==gem and gear.socketed.is_empty())
    bag.accept_write=true
    assert(bag.socket_at(1,0))
    assert(bag.writes==4 and bag.contents==[gear] and bag.get_equipped("sword")==gear)
    assert(gear.socketed.size()==1 and gear.socketed[0]["id"]==gem.definition.item_id)
    assert(bag.attempted["items"].size()==1 and bag.attempted["equipment"]["sword"]==0)
    assert(events==["contents","equipment"])
    bag.accept_write=false
    var socketed: Dictionary=bag._build_save_data()
    assert(bag.take_item_at(0)==null and bag._build_save_data()==socketed)
    bag.accept_write=true
    assert(bag.take_item_at(0)==gear and bag.contents.is_empty() and bag.get_equipped("sword")==null)
    bag.free()

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
