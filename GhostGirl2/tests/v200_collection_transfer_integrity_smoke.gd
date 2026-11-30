extends SceneTree
## M0 next roadmap slice: exact owned item survives rejected disk writes and
## vault/display moves. Synthetic in-memory inventory; no private saves.
const INVENTORY = preload("res://scripts/inventory.gd")
const TOWN_MARKET = preload("res://scripts/town_market_v323.gd")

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

func _verify_town_claims() -> bool:
    var inventory := ClaimInventory.new()
    inventory.rainbow_balance = 2
    var day := TOWN_MARKET.day_now()
    var traveler_claim := TOWN_MARKET.claim_key(day, true)
    var clue := "lanternhaven_rook_bellstone_clue"
    var rejected := inventory.buy_vesper_offer_v323(day, true) == null
    var restored := inventory.rainbow_balance == 2 and inventory.contents.is_empty() and not inventory.has_collected(traveler_claim)
    var clue_rolled_back := not inventory.commit_discovery(clue) and not inventory.has_collected(clue)
    inventory.accept_write = true
    var item := inventory.buy_vesper_offer_v323(day, true)
    var purchased := item != null and item.definition == TOWN_MARKET.offer(day, true) and inventory.rainbow_balance == 1
    var claims_separate := inventory.has_collected(traveler_claim) and not inventory.has_collected(TOWN_MARKET.claim_key(day))
    var repeat_rejected := inventory.buy_vesper_offer_v323(day, true) == null and inventory.contents.size() == 1 and inventory.rainbow_balance == 1
    var clue_recorded := inventory.commit_discovery(clue) and inventory.has_collected(clue)
    var writes := inventory.writes
    var clue_idempotent := inventory.commit_discovery(clue) and inventory.writes == writes
    inventory.free()
    return rejected and restored and clue_rolled_back and purchased and claims_separate and repeat_rejected and clue_recorded and clue_idempotent

func _verify() -> void:
    if not _verify_town_claims():
        _fail("Town purchase or clue could not commit and roll back safely")
        return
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
    _verify_bulk_storage(template)
    _verify_removal_and_socket(template)
    _verify_ground_transactions(template)
    _verify_ground_migration(template)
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

func _verify_bulk_storage(template: GhostItemData) -> void:
    var bag: ClaimInventory=ClaimInventory.new()
    var worn: GhostItemInstance=GhostItemGenerator.create(template,200990,"rare")
    var loose: GhostItemInstance=GhostItemGenerator.create(template,200991,"rare")
    var gem: GhostItemInstance=GhostItemGenerator.create(preload("res://items/moon_gem.tres"),200992,"normal")
    bag.contents.assign([loose,worn,gem])
    bag.grid_positions.assign([Vector2i(5,2),Vector2i(2,0),Vector2i(10,5)])
    bag.equipment["sword"]=1
    var before: Dictionary=bag._build_save_data()
    assert(not bag.sort_backpack() and bag._build_save_data()==before)
    var rejected: Dictionary=bag.store_all_backpack_v1(2)
    assert(not rejected["ok"] and bag._build_save_data()==before and bag.writes==2)
    bag.accept_write=true
    var result: Dictionary=bag.store_all_backpack_v1(2)
    assert(result["ok"] and result["moved"]==2 and bag.writes==3)
    assert(bag.contents==[worn] and bag.get_equipped("sword")==worn)
    assert(bag.vault.has(loose) and bag.vault.has(gem))
    assert(bag.stash_position_v284(loose).y>=24 and bag.stash_position_v284(gem).y>=24)
    assert(bag.store_all_backpack_v1()["moved"]==0 and bag.writes==3)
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

func _verify_ground_transactions(template: GhostItemData) -> void:
    var bag: ClaimInventory=ClaimInventory.new()
    assert(bag.import_legacy_ground([]))
    var gear: GhostItemInstance=bag.generate_find(template,73291,"rare","moonthorn_woods")
    gear.collector_favorite=true
    gear.sockets=1
    gear.socketed.assign([{"id":"moon_gem","name":"Moon Sapphire","stat":"spell_power_pct","value":5.0}])
    bag.contents.append(gear)
    bag.grid_positions.append(Vector2i(1,0))
    bag.equipment["sword"]=0
    var original: Dictionary=bag._build_save_data()
    var events: Array[String]=[]
    bag.contents_changed.connect(func(): events.append("contents"))
    bag.equipment_changed.connect(func(): events.append("equipment"))
    assert(bag.drop_to_ground(0,"test_drop","moonthorn_woods",Vector2(50,90))==null)
    assert(bag.writes==1 and bag.attempted["items"].is_empty() and bag.attempted["ground_drops"].size()==1)
    assert(bag._build_save_data()==original and events.is_empty())
    assert(bag.get_equipped("sword")==gear)
    bag.accept_write=true
    assert(bag.drop_to_ground(0,"test_drop","moonthorn_woods",Vector2(50,90))==gear)
    assert(bag.writes==2 and bag.contents.is_empty() and bag.ground_drops.size()==1)
    assert(events==["contents","equipment"])
    var ground_snapshot: Dictionary=JSON.parse_string(JSON.stringify(bag.attempted))
    var reopened: ClaimInventory=ClaimInventory.new()
    assert(reopened._restore_save_data(ground_snapshot))
    assert(reopened.ground_initialized and reopened.contents.is_empty() and reopened.ground_index_for("test_drop")==0)
    assert(reopened.collect_ground("test_drop","wrong_room")==null and reopened.writes==0)
    var before_pickup: Dictionary=reopened._build_save_data()
    assert(reopened.collect_ground("test_drop","moonthorn_woods")==null)
    assert(reopened.writes==1 and reopened._build_save_data()==before_pickup)
    assert(reopened.attempted["ground_drops"].is_empty() and reopened.attempted["items"].size()==1)
    reopened.accept_write=true
    var retrieved: GhostItemInstance=reopened.collect_ground("test_drop","moonthorn_woods")
    assert(retrieved!=null and retrieved.item_seed==gear.item_seed and retrieved.cosmetic_uid==gear.cosmetic_uid)
    assert(retrieved.all_stats()==gear.all_stats() and retrieved.cosmetic_snapshot()==gear.cosmetic_snapshot())
    assert(retrieved.collector_favorite and retrieved.socketed==gear.socketed and reopened.ground_drops.is_empty())
    assert(reopened.collect_ground("test_drop","moonthorn_woods")==null and reopened.writes==2)
    var final_save: Dictionary=JSON.parse_string(JSON.stringify(reopened.attempted))
    var final_bag: Node=INVENTORY.new()
    assert(final_bag._restore_save_data(final_save) and final_bag.ground_initialized and final_bag.ground_drops.is_empty())
    # An empty migrated array is authoritative; never resurrect legacy loot.
    assert(final_bag.import_legacy_ground(ground_snapshot["ground_drops"]))
    assert(final_bag.ground_drops.is_empty() and final_bag.contents.size()==1)
    final_bag.free()
    reopened.free()
    bag.free()

func _verify_ground_migration(template: GhostItemData) -> void:
    var bag: ClaimInventory=ClaimInventory.new()
    var item: GhostItemInstance=bag.generate_find(template,8911,"rare","moonthorn_woods")
    var record: Dictionary=bag._serialize_item(item,Vector2i(-1,-1))
    record.merge({"id":"legacy_1","room":"moonthorn_woods","x":100.0,"y":200.0})
    var before: Dictionary=bag._build_save_data()
    assert(not bag.import_legacy_ground([record,record.duplicate(true)]))
    assert(not bag.import_legacy_ground([{"id":"bad"}]))
    assert(not bag.ground_initialized and bag._build_save_data()==before)
    bag.contents.append(item)
    bag.grid_positions.append(Vector2i.ZERO)
    assert(not bag.import_legacy_ground([record]))
    assert(bag.contents[0]==item and not bag.ground_initialized)
    bag.contents.clear()
    bag.grid_positions.clear()
    var missing: Dictionary=record.duplicate(true)
    missing["resource"]="res://items/unavailable_fixture.tres"
    missing["id"]="missing_1"
    missing["cosmetic_uid"]=""
    missing["birth_roll_uid_v1"]=""
    assert(bag.import_legacy_ground([record,missing]))
    assert(bag.ground_drops.size()==2 and bag.ground_drops[0]==record and bag.ground_drops[1]==missing)
    assert(bag.collect_ground("missing_1","moonthorn_woods")==null and bag.writes==0)
    assert(bag.ground_drops.size()==2)
    var corrupted: Dictionary=bag._build_save_data()
    corrupted["ground_drops"]=[record,record]
    assert(not bag._restore_save_data(corrupted) and bag.ground_drops.size()==2)
    bag.free()

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
