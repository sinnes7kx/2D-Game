extends Node
## Diablo-II-inspired spatial backpack, plus separate equipment and socket crafting.
## Existing v1/v2 saves remain readable. Slots remain indexed in `contents`
## so combat, quests, equipment indices, and seeded rolls retain compatibility.
signal contents_changed
signal equipment_changed

const CODEX = preload("res://scripts/codex_discoveries.gd")
var codex_discoveries: Array = []
var rainbow_balance: int = 0
var archery_best_streak: int=0
signal progression_changed
signal chaos_changed(value: int, delta: int)
const CHAOS_RULES = preload("res://scripts/world/chaos_rules.gd")
var chaos: int = 0
# A single recurring wilderness rescue slot. The generation is its unique
# encounter identity; no ever-growing list of repeated rescue flags.
const CHAOS_RESCUE_COOLDOWN: int = 60
var chaos_road_cycle: int = 0
var chaos_road_next_at: int = 0
# Separate town wildlife generation: a new animal, never a repeated event.
const CHAOS_TOWN_COOLDOWN: int = 120
var chaos_town_cycle: int = 0
var chaos_town_next_at: int = 0

func town_hare_ready() -> bool:
	return int(Time.get_unix_time_from_system()) >= chaos_town_next_at

func commit_town_hare_event(generation: int, step: int) -> bool:
	if generation != chaos_town_cycle or step < 0 or step > 1 or not town_hare_ready() or palette_lab_active or not save_block_reason.is_empty():
		return false
	var previous: int = chaos
	var previous_ready: int = chaos_town_next_at
	chaos = CHAOS_RULES.next_value(chaos, step)
	chaos_town_cycle += 1
	chaos_town_next_at = int(Time.get_unix_time_from_system()) + CHAOS_TOWN_COOLDOWN
	if not _commit_inventory_edit():
		chaos = previous
		chaos_town_cycle = generation
		chaos_town_next_at = previous_ready
		return false
	if chaos != previous:
		chaos_changed.emit(chaos, chaos - previous)
	return true

func road_hare_ready() -> bool:
	return int(Time.get_unix_time_from_system()) >= chaos_road_next_at

func commit_road_hare_event(generation: int, step: int) -> bool:
	if generation != chaos_road_cycle or step < -1 or step > 1 or not road_hare_ready() or palette_lab_active or not save_block_reason.is_empty():
		return false
	var previous: int = chaos
	var previous_ready: int = chaos_road_next_at
	chaos = CHAOS_RULES.next_value(chaos, step)
	chaos_road_cycle += 1
	chaos_road_next_at = int(Time.get_unix_time_from_system()) + CHAOS_RESCUE_COOLDOWN
	if not _commit_inventory_edit():
		chaos = previous
		chaos_road_cycle = generation
		chaos_road_next_at = previous_ready
		return false
	if chaos != previous:
		chaos_changed.emit(chaos, chaos - previous)
	return true

# One resolved event and its signed value are written in the same inventory
# transaction. Zero is allowed for unwitnessed animal deaths; capped rescues
# still resolve once. Debug palette lab cannot generate durable morality.
func commit_chaos_act(event_id: String, step: int) -> bool:
	if not event_id.begins_with("chaos:") or event_id.length() > 140 or step < -1 or step > 1 or palette_lab_active or not save_block_reason.is_empty() or has_collected(event_id):
		return false
	var previous: int = chaos
	chaos = CHAOS_RULES.next_value(chaos, step)
	collected_pickups[event_id] = true
	if not _commit_inventory_edit():
		chaos = previous
		collected_pickups.erase(event_id)
		return false
	if chaos != previous:
		chaos_changed.emit(chaos, chaos - previous)
	return true

const PROGRESSION=preload("res://scripts/character_progression.gd")
const QUIET_ECHOES=preload("res://scripts/world/quiet_echoes.gd")
const SET_BONUSES=preload("res://scripts/equipment_set_bonuses.gd")
const CONDENSED_SAPPHIRE: GhostItemData=preload("res://items/condensed_moon_sapphire.tres")
var character_xp: int=0
var skill_ranks: Dictionary={}

func character_level() -> int:
	return PROGRESSION.level(character_xp)

func gain_character_xp(amount: int) -> bool:
	if amount<=0 or palette_lab_active or not save_block_reason.is_empty():
		return false
	var before: int=character_xp
	character_xp=mini(PROGRESSION.threshold(PROGRESSION.MAX_LEVEL),before+mini(amount,100))
	if character_xp==before:
		return false
	if not save_game():
		character_xp=before
		return false
	progression_changed.emit()
	return true

func learn_skill_node(key: String) -> bool:
	if palette_lab_active or not save_block_reason.is_empty() or not PROGRESSION.can_learn(key,character_xp,skill_ranks):
		return false
	var old: Dictionary=skill_ranks.duplicate()
	skill_ranks[key]=int(skill_ranks.get(key,0))+1
	if not save_game():
		skill_ranks=old
		return false
	progression_changed.emit()
	equipment_changed.emit()
	return true

func equipped_set_count() -> int:
	var count: int=0
	for slot in equipment.keys():
		if SET_BONUSES.qualifies(get_equipped(str(slot))):
			count+=1
	return count

func crucible_eligible(item: GhostItemInstance) -> bool:
	if item==null or item.definition==null or item.definition.item_id!="moon_gem" or item.definition.unique or item.quality!="normal":
		return false
	var index: int=contents.find(item)
	return is_backpack_index(index) and not item.collector_locked and not item.collector_favorite and item.exhibition_slot<0 and not item.ethereal and not item.rainbow_skin and not item.has_chrome() and item.special_effect_v303==0 and item.socketed.is_empty() and item.saved_cosmetic_looks.is_empty()

func crucible_candidates() -> Array[GhostItemInstance]:
	var result: Array[GhostItemInstance]=[]
	for item in contents:
		if crucible_eligible(item):
			result.append(item)
	return result

# One explicit recipe, one atomic ownership commit. No random rare crafting.
func transmute_sapphires(selected: Array[GhostItemInstance]) -> GhostItemInstance:
	last_add_failure=""
	if palette_lab_active or not save_block_reason.is_empty() or selected.size()!=3:
		last_add_failure="TRANSMUTATION UNAVAILABLE"
		return null
	var indices: Array[int]=[]
	for item in selected:
		if not crucible_eligible(item) or indices.has(contents.find(item)):
			last_add_failure="SELECT THREE DISTINCT UNPROTECTED MOON SAPPHIRES"
			return null
		indices.append(contents.find(item))
	var previous_contents: Array[GhostItemInstance]=contents.duplicate()
	var previous_positions: Array[Vector2i]=grid_positions.duplicate()
	var previous_equipment: Dictionary=equipment.duplicate()
	var previous_codex: Array=codex_discoveries.duplicate(true)
	indices.sort()
	indices.reverse()
	for index in indices:
		_remove_item_at(index)
	var output: GhostItemInstance=GhostItemGenerator.create(CONDENSED_SAPPHIRE,absi(hash(str(selected[0].item_seed)+":"+str(selected[1].item_seed)+":"+str(selected[2].item_seed))),"normal")
	output.stamp_origin("crafted_mourning_crucible")
	var pos: Vector2i=_first_open(output)
	if pos.x>=0:
		contents.append(output)
		grid_positions.append(pos)
		if save_game():
			contents_changed.emit()
			equipment_changed.emit()
			return output
	contents=previous_contents
	grid_positions=previous_positions
	equipment=previous_equipment
	codex_discoveries=previous_codex
	last_add_failure="SAVE OR SPACE UNAVAILABLE · INGREDIENTS UNCHANGED"
	return null

func record_archery_best(value: int) -> bool:
	if value<=archery_best_streak or value>1000000:
		return false
	var old: int=archery_best_streak
	archery_best_streak=value
	if not _commit_inventory_edit():
		archery_best_streak=old
		return false
	return true
# Crafting balances are separate from collectible cosmetic currency.
var iron_v340: int = 0
var ash_v340: int = 0
const MATERIAL_CAP_V340: int = 9999

func claim_material_cache_v340(key: String) -> bool:
	const CACHES = {"v340_cellar_iron": Vector2i(3, 0), "v340_loft_ash": Vector2i(0, 2), "v340_workshop_iron": Vector2i(2, 1), "v340_undercroft_iron": Vector2i(4, 1), "v340_cistern_ash": Vector2i(2, 3), "v340_chapel_iron": Vector2i(3, 2), "v340_foundry_ash": Vector2i(5, 4), "v340_lodge_wood": Vector2i(2, 1), "v340_apothecary_ash": Vector2i(0, 2), "kingdom_sootgate_cache": Vector2i(3, 2), "kingdom_glasswater_cache": Vector2i(4, 3), "kingdom_thorn_archive_cache": Vector2i(5, 2), "kingdom_bell_ossuary_cache": Vector2i(3, 3), "kingdom_warden_bridge_cache": Vector2i(4, 2), "kingdom_crown_court_cache": Vector2i(5, 3), "kingdom_astral_garden_cache": Vector2i(3, 2), "kingdom_queens_reliquary_cache": Vector2i(4, 3)}
	if not CACHES.has(key) or has_collected(key):
		return false
	var amount: Vector2i = CACHES[key]
	if iron_v340 + amount.x > MATERIAL_CAP_V340 or ash_v340 + amount.y > MATERIAL_CAP_V340:
		return false
	iron_v340 += amount.x
	ash_v340 += amount.y
	collected_pickups[key] = true
	if not _commit_inventory_edit():
		iron_v340 -= amount.x
		ash_v340 -= amount.y
		collected_pickups.erase(key)
		return false
	contents_changed.emit()
	return true

# Only plain, unequipped, unprotected spare weapons can be dismantled.
func salvage_yield_v340(index: int) -> Vector2i:
	var item: GhostItemInstance = get_item(index)
	if item == null or item.definition == null or is_equipped_index(index):
		return Vector2i.ZERO
	if item.get_slot() != "sword" or item.definition.unique or item.quality not in ["normal", "magic"]:
		return Vector2i.ZERO
	if item.collector_locked or item.collector_favorite or item.exhibition_slot >= 0 or item.ethereal or item.rainbow_skin or item.has_chrome() or item.forge_rank_v334 > 0 or item.special_effect_v303 != 0:
		return Vector2i.ZERO
	if not item.socketed.is_empty() or not item.saved_cosmetic_looks.is_empty() or not item.weapon_mod.is_empty():
		return Vector2i.ZERO
	return Vector2i(2, 1) if item.quality == "magic" else Vector2i(1, 0)

func salvage_quote_v340() -> Dictionary:
	for index in range(contents.size()):
		var amount: Vector2i = salvage_yield_v340(index)
		if amount != Vector2i.ZERO and iron_v340 + amount.x <= MATERIAL_CAP_V340 and ash_v340 + amount.y <= MATERIAL_CAP_V340:
			return {"item": contents[index], "yield": amount}
	return {}

func salvage_candidates_v340() -> Array[GhostItemInstance]:
	var result: Array[GhostItemInstance] = []
	for index in range(contents.size()):
		if salvage_yield_v340(index) != Vector2i.ZERO:
			result.append(contents[index])
	return result

func salvage_weapon_v340(expected: GhostItemInstance) -> bool:
	var index: int = contents.find(expected)
	if index < 0:
		return false
	var amount: Vector2i = salvage_yield_v340(index)
	if amount == Vector2i.ZERO or iron_v340 + amount.x > MATERIAL_CAP_V340 or ash_v340 + amount.y > MATERIAL_CAP_V340:
		return false
	var pos: Vector2i = grid_positions[index]
	var previous_equipment: Dictionary = equipment.duplicate()
	_remove_item_at(index)
	iron_v340 += amount.x
	ash_v340 += amount.y
	if not _commit_inventory_edit():
		contents.insert(index, expected)
		grid_positions.insert(index, pos)
		equipment = previous_equipment
		iron_v340 -= amount.x
		ash_v340 -= amount.y
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

# Vesper exchanges cosmetic currency for scarce tempering ash, on demand.
func buy_ash_v340() -> bool:
	if rainbow_balance < 1 or ash_v340 >= MATERIAL_CAP_V340:
		return false
	rainbow_balance -= 1
	ash_v340 += 1
	if not _commit_inventory_edit():
		rainbow_balance += 1
		ash_v340 -= 1
		return false
	contents_changed.emit()
	return true

func material_quote_v340() -> Dictionary:
	var item: GhostItemInstance = get_equipped("sword")
	if item == null or not contents.has(item):
		return {"error": "EQUIP A WEAPON FIRST"}
	if item.collector_locked or item.is_broken():
		return {"error": "WEAPON IS LOCKED OR BROKEN"}
	var rank: int = item.forge_rank_v334
	if rank >= item.MAX_FORGE_RANK_V334:
		return {"error": "WEAPON IS FULLY TEMPERED"}
	var cost := Vector2i(2 * (rank + 1), rank + 1)
	if iron_v340 < cost.x or ash_v340 < cost.y:
		return {"error": "NEED %d IRON + %d ASH · OWN %d / %d" % [cost.x, cost.y, iron_v340, ash_v340]}
	return {"item": item, "rank": rank, "cost": cost, "before": item.weapon_damage(), "after": item.weapon_damage_at_forge_rank_v334(rank + 1)}

func temper_materials_v340(expected: GhostItemInstance, expected_rank: int) -> bool:
	var quote: Dictionary = material_quote_v340()
	if quote.has("error") or quote.get("item") != expected or int(quote.get("rank", -1)) != expected_rank:
		return false
	var cost: Vector2i = quote["cost"]
	iron_v340 -= cost.x
	ash_v340 -= cost.y
	expected.forge_rank_v334 += 1
	if not _commit_inventory_edit():
		iron_v340 += cost.x
		ash_v340 += cost.y
		expected.forge_rank_v334 = expected_rank
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true


# One Rainbow buys a permanent skin on this owned item. Transaction is saved atomically.
func spend_rainbow(item: GhostItemInstance) -> bool:
	if item == null or rainbow_balance < 1 or item.rainbow_skin or item.get_slot() not in ["sword", "wand"] or (not contents.has(item) and not vault.has(item)):
		return false
	rainbow_balance -= 1
	item.rainbow_skin = true
	if not _commit_inventory_edit():
		rainbow_balance += 1
		item.rainbow_skin = false
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

# Smithing is an in-place, atomic edit; no rolls, sockets or identity are recreated.
func forge_quote_v334() -> Dictionary:
	var item: GhostItemInstance = get_equipped("sword")
	if item == null or not contents.has(item):
		return {"error": "EQUIP A WEAPON FIRST"}
	if item.collector_locked or item.is_broken():
		return {"error": "WEAPON IS LOCKED OR BROKEN"}
	var rank: int = item.forge_rank_v334
	if rank >= item.MAX_FORGE_RANK_V334:
		return {"error": "WEAPON IS FULLY TEMPERED"}
	var cost: int = rank + 1
	if rainbow_balance < cost:
		return {"error": "TEMPERING REQUIRES %d RAINBOWS" % cost}
	return {"item": item, "rank": rank, "cost": cost, "before": item.weapon_damage(), "after": item.weapon_damage_at_forge_rank_v334(rank + 1)}

func temper_equipped_v334(expected: GhostItemInstance, expected_rank: int) -> bool:
	var quote: Dictionary = forge_quote_v334()
	if quote.has("error") or quote.get("item") != expected or int(quote.get("rank", -1)) != expected_rank:
		return false
	var cost: int = int(quote["cost"])
	rainbow_balance -= cost
	expected.forge_rank_v334 += 1
	if not _commit_inventory_edit():
		expected.forge_rank_v334 = expected_rank
		rainbow_balance += cost
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

func grant_rainbow(amount: int = 1) -> bool:
	if amount <= 0 or rainbow_balance > 1000000 - amount:
		return false
	rainbow_balance += amount
	if not _commit_inventory_edit():
		rainbow_balance -= amount
		return false
	contents_changed.emit()
	return true
# A purchase debits the existing Rainbow balance and claims the exact
# item in the same inventory transaction. Failed space/save checks refund it.
func buy_vesper_offer_v323(day: int, traveling: bool = false) -> GhostItemInstance:
	const MARKET = preload("res://scripts/town_market_v323.gd")
	last_add_failure = ""
	if day != MARKET.day_now():
		last_add_failure = "THE OFFER HAS ROTATED · REOPEN THE MARKET"
		return null
	var key: String = MARKET.claim_key(day, traveling)
	if has_collected(key):
		last_add_failure = "TODAY'S OFFER IS SOLD OUT"
		return null
	if rainbow_balance < MARKET.COST:
		last_add_failure = "NOT ENOUGH RAINBOWS"
		return null
	rainbow_balance -= MARKET.COST
	var item: GhostItemInstance = claim_loot(MARKET.offer(day, traveling), key, MARKET.seed_for_day(day, traveling), "rare", "")
	if item == null:
		rainbow_balance += MARKET.COST
		return null
	return item

const ROLL_CODE_V1931 = preload("res://scripts/collector_roll_code_v1931.gd")
const SAVE_FILE: String = "user://ghost_girl_treasures_v2.json"
const LEGACY_SAVE_FILE: String = "user://ghost_girl_treasures_v1.json"
const LEGACY_GROUND_FILE: String="user://ghost_girl_ground_loot_v1.json"
# Presence of ground_drops in the atomic save is the migration marker.
var ground_initialized: bool=false
var ground_drops: Array[Dictionary]=[]
const GRID_COLUMNS: int = 11
const GRID_ROWS: int = 6
const GRID_PAGES: int = 1
const BACKPACK_LAYOUT_VERSION: int = 1
# Worn objects remain in the canonical ownership array, but occupy no cells.
const EQUIPPED_POSITION := Vector2i(-1, -1)
## Retained for old scene compatibility; the actual capacity is spatial.
@export_range(6, 480, 1) var capacity: int = 480
var last_add_failure: String = ""
const SPECIAL_JEWEL_MALADY: GhostItemData = preload("res://items/malady_jewel.tres")
const SPECIAL_JEWEL_DELIRIUM: GhostItemData = preload("res://items/delirium_jewel.tres")
const SPECIAL_JEWEL_EXILE: GhostItemData = preload("res://items/exile_jewel.tres")
const SPECIAL_JEWELS: Array[GhostItemData] = [SPECIAL_JEWEL_MALADY, SPECIAL_JEWEL_DELIRIUM, SPECIAL_JEWEL_EXILE]
const PERMANENT_HOOK: GhostItemData=preload("res://items/permanent_moonrose_hook.tres")
const HOOK_FINISH_NAMES: Array[String]=["Original rose","Moon silver","Winter blue","Crimson velvet","Antique gold","Amethyst"]
const HOOK_FINISH_COLORS: Array[Color]=[Color.WHITE,Color("d9e3ef"),Color("94ccff"),Color("c26e88"),Color("eac58b"),Color("b49be4")]
# A fixed equipment instance lives outside transferable collection indices.
# Full backpacks, stash moves and index remapping cannot dislodge it.
var permanent_hook: GhostItemInstance
var hook_finish: int=0
var lantern_rank: int=0
var hook_rank: int=0
const TOOL_MAX_RANK: int=3
const LANTERN_BASE_DIAMETER: float=600.0

func lantern_diameter() -> float:
	return LANTERN_BASE_DIAMETER*(1.0+0.15*lantern_rank)

func tool_rank(tool: String) -> int:
	return lantern_rank if tool=="lantern" else hook_rank

func can_upgrade_bound_tool(tool: String) -> bool:
	return tool in ["lantern","hook"] and tool_rank(tool)<TOOL_MAX_RANK and save_block_reason.is_empty()

func upgrade_bound_tool(tool: String) -> bool:
	if not can_upgrade_bound_tool(tool):
		return false
	if tool=="lantern":
		lantern_rank+=1
	else:
		hook_rank+=1
	if not _commit_inventory_edit():
		if tool=="lantern":
			lantern_rank-=1
		else:
			hook_rank-=1
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

var contents: Array[GhostItemInstance] = []
var grid_positions: Array[Vector2i] = []  # y = page * GRID_ROWS + local row
var equipment: Dictionary = {"dress": -1, "wings": -1, "helm": -1, "trinket": -1, "charm": -1, "wand": -1, "sword": -1, "companion": -1}
var collected_pickups: Dictionary = {}
const VAULT_CAPACITY: int = 1024
const STASH_COLS: int = 12
const STASH_ROWS: int = 12
const STASH_PAGES: int = 32
var stash_positions_v284: Dictionary = {}
const EXHIBITION_CAPACITY: int = 6
var vault: Array[GhostItemInstance] = []
var unresolved_vault: Array[Dictionary] = []
# Unavailable or overflow backpack records remain recoverable, not playable.
var unresolved_backpack: Array[Dictionary] = []
var save_block_reason: String = ""
# Process-lifetime sandbox; a scene reload cannot re-enable saving.
static var palette_lab_active: bool=false
# Debug-only live instances stay out of serialization and preserve temporary palettes.
var admin_ground_instances: Dictionary[String,GhostItemInstance]={}
var last_admin_drop_id: String=""
var migration_backup_source: String = ""
var migration_backup_tag: String=".pre-grid6"

func _ready() -> void:
	load_game()

func get_item_size(item: GhostItemInstance) -> Vector2i:
	if item == null or item.definition == null:
		return Vector2i.ONE
	var definition: GhostItemData = item.definition
	# Compact weapon footprints are shared by backpack and stash. Other
	# item definitions retain their authored dimensions.
	if definition.item_class == "equipment":
		if definition.equip_slot == "wand":
			return Vector2i(1,2)
		if definition.equip_slot == "sword":
			match definition.weapon_style:
				"maul", "axe", "bow", "crossbow", "dual_sword", "dual_dagger": return Vector2i(2,2)
				"scythe": return Vector2i(2,3)
				"spear", "halberd": return Vector2i(1,3)
				_: return Vector2i(1,2)
	if definition.inventory_width > 0 and definition.inventory_height > 0:
		return Vector2i(definition.inventory_width, definition.inventory_height)
	if definition.item_class != "equipment":
		return Vector2i.ONE
	match definition.equip_slot:
		"dress": return Vector2i(2, 3)
		"wings", "helm": return Vector2i(2, 2)
		"wand": return Vector2i(1, 3)
		"sword": return Vector2i(2, 3)
		"trinket", "charm": return Vector2i.ONE
		_: return Vector2i(2, 2)

func is_equipped_index(index: int) -> bool:
	return index >= 0 and equipment.values().has(index)

func is_backpack_index(index: int) -> bool:
	return index >= 0 and index < contents.size() and index < grid_positions.size() and not is_equipped_index(index) and grid_positions[index].x >= 0 and grid_positions[index].y >= 0

func get_position(index: int) -> Vector2i:
	return grid_positions[index] if is_backpack_index(index) else EQUIPPED_POSITION

func get_grid_index(page: int, x: int, y: int) -> int:
	if page < 0 or page >= GRID_PAGES or x < 0 or x >= GRID_COLUMNS or y < 0 or y >= GRID_ROWS:
		return -1
	var absolute_y: int = page * GRID_ROWS + y
	for i in range(contents.size()):
		if not is_backpack_index(i):
			continue
		var pos: Vector2i = get_position(i)
		var size: Vector2i = get_item_size(contents[i])
		if pos.x <= x and x < pos.x + size.x and pos.y <= absolute_y and absolute_y < pos.y + size.y:
			return i
	return -1

func _fits(item: GhostItemInstance, place: Vector2i, ignore_index: int = -1) -> bool:
	var size: Vector2i = get_item_size(item)
	var page: int = int(floor(float(place.y) / float(GRID_ROWS)))
	if page < 0 or page >= GRID_PAGES or place.x < 0 or place.x + size.x > GRID_COLUMNS:
		return false
	if place.y < page * GRID_ROWS or place.y + size.y > (page + 1) * GRID_ROWS:
		return false
	for i in range(contents.size()):
		if i == ignore_index or not is_backpack_index(i):
			continue
		var other: Vector2i = get_position(i)
		var other_size: Vector2i = get_item_size(contents[i])
		if place.x < other.x + other_size.x and place.x + size.x > other.x and place.y < other.y + other_size.y and place.y + size.y > other.y:
			return false
	return true

func _first_open(item: GhostItemInstance) -> Vector2i:
	for page in range(GRID_PAGES):
		for row in range(GRID_ROWS):
			for col in range(GRID_COLUMNS):
				var pos: Vector2i = Vector2i(col, page * GRID_ROWS + row)
				if _fits(item, pos):
					return pos
	return Vector2i(-1, -1)

func add_pickup(template: GhostItemData, pickup_id: String, item_seed: int, origin: String = "") -> GhostItemInstance:
	return claim_loot(template,pickup_id,item_seed,"",origin)

# Single transaction for one-time world rewards. The claim flag and exact
# rolled item must reach the same atomic inventory file, or neither does.
func claim_loot(template: GhostItemData,pickup_id: String,seed_value: int,forced_quality: String="",origin: String="") -> GhostItemInstance:
	if pickup_id.is_empty() or collected_pickups.has(pickup_id):
		last_add_failure="ALREADY COLLECTED" if not pickup_id.is_empty() else "INVALID PICKUP"
		return null
	return _acquire_loot(template,seed_value,forced_quality,origin,pickup_id)

func _resolve_socketable_loot_template(template: GhostItemData, seed_value: int) -> GhostItemData:
	if template == null or template.unique or template.item_class not in ["gem", "rune"]:
		return template
	# About 1 in 29 socketable drops becomes a named unique jewel. The seed
	# deterministically selects which jewel so two identical world drops remain
	# reproducible, while duplicates gracefully fall back to the normal loot.
	if posmod(seed_value, 29) != 0:
		return template
	var start: int = posmod(int(seed_value / 29), SPECIAL_JEWELS.size())
	for step in range(SPECIAL_JEWELS.size()):
		var jewel: GhostItemData = SPECIAL_JEWELS[posmod(start + step, SPECIAL_JEWELS.size())]
		if jewel != null and not has_item(jewel.item_id):
			return jewel
	return template

func add_loot(template: GhostItemData, seed_value: int, forced_quality: String = "", origin: String = "") -> GhostItemInstance:
	return _acquire_loot(template,seed_value,forced_quality,origin,"")

func _acquire_loot(template: GhostItemData,seed_value: int,forced_quality: String,origin: String,pickup_id: String) -> GhostItemInstance:
	last_add_failure=""
	if template==null:
		last_add_failure="ITEM UNAVAILABLE"
		return null
	template=_resolve_socketable_loot_template(template,seed_value)
	if template.unique and has_item(template.item_id):
		last_add_failure="UNIQUE ITEM ALREADY OWNED"
		return null
	var item: GhostItemInstance=generate_find(template,seed_value,forced_quality,origin)
	return _commit_acquired_item(item,pickup_id)

# A rejected save must not consume a pickup, mutate the journal, or notify
# observers that ownership changed. Reuse the sandbox's in-memory commit
# policy without allowing it to write the player's real save.
func _commit_acquired_item(item: GhostItemInstance,pickup_id: String="",ground_index: int=-1) -> GhostItemInstance:
	last_add_failure=""
	if item==null or item.definition==null or item.get_slot()=="hook":
		last_add_failure="ITEM UNAVAILABLE"
		return null
	if contents.has(item) or vault.has(item):
		last_add_failure="ITEM ALREADY OWNED"
		return null
	if not pickup_id.is_empty() and collected_pickups.has(pickup_id):
		last_add_failure="ALREADY COLLECTED"
		return null
	var pos: Vector2i=_first_open(item)
	if pos.x<0:
		last_add_failure="NO FITTING SPACE · TRY SORT OR STASH"
		return null
	var old_journal: Array=codex_discoveries.duplicate(true)
	var removed_ground: Dictionary={}
	if ground_index>=0:
		if ground_index>=ground_drops.size():
			last_add_failure="GROUND TREASURE UNAVAILABLE"
			return null
		removed_ground=ground_drops[ground_index]
		ground_drops.remove_at(ground_index)
	contents.append(item)
	grid_positions.append(pos)
	if not pickup_id.is_empty():
		collected_pickups[pickup_id]=true
	CODEX.add_find(codex_discoveries,item)
	if not _commit_inventory_edit():
		contents.pop_back()
		grid_positions.pop_back()
		if not pickup_id.is_empty():
			collected_pickups.erase(pickup_id)
		codex_discoveries=old_journal
		if ground_index>=0:
			ground_drops.insert(ground_index,removed_ground)
		last_add_failure="SAVE UNAVAILABLE · TREASURE NOT COLLECTED"
		return null
	contents_changed.emit()
	equipment_changed.emit()
	preload("res://scripts/item_foley_v327.gd").play(self,item.definition)
	return item

# A persistent environmental discovery is visible only after its flag
# has joined the same save policy as the collection.
func commit_discovery(key: String) -> bool:
	if key.is_empty() or not save_block_reason.is_empty():
		return false
	if has_collected(key):
		return true
	collected_pickups[key]=true
	if not _commit_inventory_edit():
		collected_pickups.erase(key)
		return false
	return true

# The final clue and its modest XP reward are one save transaction.
# Never give XP twice, including after reload, or in the debug palette lab.
func quiet_echo_count() -> int:
	return QUIET_ECHOES.count(collected_pickups)

func commit_quiet_echo(key: String) -> int:
	if not QUIET_ECHOES.accepts(key) or palette_lab_active or not save_block_reason.is_empty():
		return QUIET_ECHOES.Result.FAILED
	if has_collected(key):
		return QUIET_ECHOES.Result.REPEAT
	var previous_xp: int = character_xp
	collected_pickups[key] = true
	var complete: bool = quiet_echo_count() == QUIET_ECHOES.KEYS.size()
	if complete:
		character_xp = mini(PROGRESSION.threshold(PROGRESSION.MAX_LEVEL), previous_xp + QUIET_ECHOES.REWARD_XP)
	if not save_game():
		collected_pickups.erase(key)
		character_xp = previous_xp
		return QUIET_ECHOES.Result.FAILED
	if character_xp != previous_xp:
		progression_changed.emit()
	return QUIET_ECHOES.Result.COMPLETE if complete else QUIET_ECHOES.Result.RECORDED

func has_collected(pickup_id: String) -> bool:
	return collected_pickups.has(pickup_id)

func has_item(item_id: String) -> bool:
	if item_id==PERMANENT_HOOK.item_id:
		return true
	for item in contents:
		if item.definition != null and item.definition.item_id == item_id:
			return true
	return false

func get_item(index: int) -> GhostItemInstance:
	return contents[index] if index >= 0 and index < contents.size() else null

func equipped_index(slot: String) -> int:
	return int(equipment.get(slot, -1))

func get_equipped(slot: String) -> GhostItemInstance:
	if slot=="hook":
		if permanent_hook==null:
			permanent_hook=GhostItemInstance.new()
			permanent_hook.definition=PERMANENT_HOOK
			permanent_hook.item_seed=325001
			permanent_hook.quality="normal"
			permanent_hook.collector_locked=true
		return permanent_hook
	return get_item(equipped_index(slot))

func hook_finish_color() -> Color:
	return HOOK_FINISH_COLORS[clampi(hook_finish,0,HOOK_FINISH_COLORS.size()-1)]

func hook_finish_name() -> String:
	return HOOK_FINISH_NAMES[clampi(hook_finish,0,HOOK_FINISH_NAMES.size()-1)]

func cycle_hook_finish() -> bool:
	return select_hook_finish(posmod(hook_finish+1,HOOK_FINISH_NAMES.size()))

func select_hook_finish(index: int) -> bool:
	last_add_failure=""
	if index<0 or index>=HOOK_FINISH_NAMES.size():
		return false
	if index==hook_finish:
		return true
	var previous: int=hook_finish
	hook_finish=index
	if not _commit_inventory_edit():
		hook_finish=previous
		last_add_failure="SAVE UNAVAILABLE · HOOK UNCHANGED"
		return false
	equipment_changed.emit()
	return true

func equip_at(index: int) -> bool:
	last_add_failure = ""
	var item: GhostItemInstance = get_item(index)
	if item == null or item.is_broken() or item.get_slot() == "none" or not equipment.has(item.get_slot()):
		return false
	if equipped_index(item.get_slot()) == index:
		return true
	if not is_backpack_index(index):
		return false
	var before: Dictionary = equipment.duplicate()
	var positions_before: Array[Vector2i] = grid_positions.duplicate()
	var origin: Vector2i = grid_positions[index]
	var displaced: Array[int] = []
	var slot: String = item.get_slot()
	var affected: Array[String] = [slot]
	if slot == "sword":
		affected.append("wand")
	elif slot == "wand":
		affected.append("sword")
	for key in affected:
		var old: int = equipped_index(key)
		if old >= 0 and old != index and not displaced.has(old):
			displaced.append(old)
		equipment[key] = -1
	equipment[slot] = index
	grid_positions[index] = EQUIPPED_POSITION
	for old in displaced:
		grid_positions[old] = EQUIPPED_POSITION
	for old in displaced:
		var previous: GhostItemInstance = get_item(old)
		if previous == null:
			continue
		var place: Vector2i = origin if _fits(previous, origin, old) else _first_open(previous)
		if place.x < 0:
			equipment = before
			grid_positions = positions_before
			last_add_failure = "NO ROOM FOR UNEQUIPPED ITEM · FREE BACKPACK SPACE"
			return false
		grid_positions[old] = place
	if not _commit_inventory_edit():
		equipment = before
		grid_positions = positions_before
		last_add_failure = "SAVE UNAVAILABLE · EQUIPMENT UNCHANGED"
		return false
	equipment_changed.emit()
	contents_changed.emit()
	preload("res://scripts/item_foley_v327.gd").play(self,item.definition)
	return true

func toggle_equipped_at(index: int) -> bool:
	var item: GhostItemInstance = get_item(index)
	if item == null or not equipment.has(item.get_slot()):
		return false
	if equipped_index(item.get_slot()) == index:
		return unequip(item.get_slot())
	return equip_at(index)

func unequip(slot: String) -> bool:
	last_add_failure = ""
	if slot=="hook":
		last_add_failure="MOONROSE HOOK IS PERMANENTLY BOUND"
		return false
	var index: int = equipped_index(slot)
	var item: GhostItemInstance = get_item(index)
	if item == null:
		return false
	var place: Vector2i = _first_open(item)
	if place.x < 0:
		last_add_failure = "NO ROOM TO UNEQUIP · FREE BACKPACK SPACE"
		return false
	var original: Vector2i = grid_positions[index]
	equipment[slot] = -1
	grid_positions[index] = place
	if not _commit_inventory_edit():
		equipment[slot] = index
		grid_positions[index] = original
		last_add_failure = "SAVE UNAVAILABLE · EQUIPMENT UNCHANGED"
		return false
	equipment_changed.emit()
	contents_changed.emit()
	preload("res://scripts/item_foley_v327.gd").play(self,item.definition)
	return true

# Reserve the held item in its original slot until an atomic move commits.
# Single-item swaps exchange footprints; multi-item overlap is never destructive.
func placement_v284(index: int, page: int, col: int, row: int) -> Dictionary:
	var item: GhostItemInstance = get_item(index)
	var pos: Vector2i = Vector2i(col,page*GRID_ROWS+row)
	if item==null or not is_backpack_index(index) or page<0 or page>=GRID_PAGES or row<0 or row>=GRID_ROWS or not _grid_bounds_v284(item,pos,GRID_COLUMNS,GRID_ROWS,GRID_PAGES):
		return {"ok":false}
	var hits: Array[int] = []
	for i in range(contents.size()):
		if i!=index and is_backpack_index(i) and _overlap_v284(item,pos,contents[i],grid_positions[i]):
			hits.append(i)
	if hits.is_empty():
		return {"ok":true,"swap":-1}
	if hits.size()!=1:
		return {"ok":false}
	var other: int = hits[0]
	var origin: Vector2i = grid_positions[index]
	if not _grid_bounds_v284(contents[other],origin,GRID_COLUMNS,GRID_ROWS,GRID_PAGES) or _overlap_v284(item,pos,contents[other],origin):
		return {"ok":false}
	for i in range(contents.size()):
		if i!=index and i!=other and is_backpack_index(i) and _overlap_v284(contents[other],origin,contents[i],grid_positions[i]):
			return {"ok":false}
	return {"ok":true,"swap":other}

func place_or_swap_v284(index: int,page: int,col: int,row: int,persist: bool=true) -> bool:
	var plan: Dictionary = placement_v284(index,page,col,row)
	if not bool(plan.get("ok",false)):
		return false
	var before: Array[Vector2i] = grid_positions.duplicate()
	var other: int = int(plan["swap"])
	if other>=0:
		grid_positions[other]=grid_positions[index]
	grid_positions[index]=Vector2i(col,page*GRID_ROWS+row)
	if persist and not _commit_inventory_edit():
		grid_positions=before
		return false
	contents_changed.emit()
	if persist:
		preload("res://scripts/item_foley_v327.gd").play(self,get_item(index).definition)
	return true

func _grid_bounds_v284(item: GhostItemInstance,pos: Vector2i,cols: int,rows: int,pages: int) -> bool:
	var footprint: Vector2i = get_item_size(item)
	return pos.x>=0 and pos.y>=0 and pos.x+footprint.x<=cols and pos.y<rows*pages and posmod(pos.y,rows)+footprint.y<=rows

func _overlap_v284(a: GhostItemInstance,pa: Vector2i,b: GhostItemInstance,pb: Vector2i) -> bool:
	return Rect2i(pa,get_item_size(a)).intersects(Rect2i(pb,get_item_size(b)))

func stash_position_v284(item: GhostItemInstance) -> Vector2i:
	return stash_positions_v284.get(item,Vector2i(-1,-1))

func stash_fits_v284(item: GhostItemInstance,pos: Vector2i) -> bool:
	if not _grid_bounds_v284(item,pos,STASH_COLS,STASH_ROWS,STASH_PAGES):
		return false
	for other in stash_positions_v284:
		if other!=item and _overlap_v284(item,pos,other,stash_positions_v284[other]):
			return false
	return true

func stash_open_v284(item: GhostItemInstance,preferred_page: int=-1) -> Vector2i:
	var first: int = preferred_page if preferred_page>=0 else 0
	var last: int = first+1 if preferred_page>=0 else STASH_PAGES
	var footprint: Vector2i = get_item_size(item)
	if first>=STASH_PAGES or footprint.x>STASH_COLS or footprint.y>STASH_ROWS:
		return Vector2i(-1,-1)
	# Build a compact occupancy mask once per search, rather than testing
	# every existing item against every candidate on all 32 pages.
	var occupied: PackedByteArray = PackedByteArray()
	occupied.resize(STASH_COLS*STASH_ROWS*STASH_PAGES)
	for other in stash_positions_v284:
		if other==item:
			continue
		var p: Vector2i = stash_positions_v284[other]
		if not _grid_bounds_v284(other,p,STASH_COLS,STASH_ROWS,STASH_PAGES):
			continue
		var extent: Vector2i = get_item_size(other)
		for dy in range(extent.y):
			for dx in range(extent.x):
				occupied[(p.y+dy)*STASH_COLS+p.x+dx]=1
	for page in range(first,last):
		for y in range(STASH_ROWS-footprint.y+1):
			for x in range(STASH_COLS-footprint.x+1):
				var free: bool = true
				for dy in range(footprint.y):
					for dx in range(footprint.x):
						if occupied[(page*STASH_ROWS+y+dy)*STASH_COLS+x+dx]!=0:
							free=false
							break
					if not free:
						break
				if free:
					return Vector2i(x,page*STASH_ROWS+y)
	return Vector2i(-1,-1)

func sync_stash_v284() -> void:
	for item in stash_positions_v284.keys():
		if not vault.has(item):
			stash_positions_v284.erase(item)
	for item in vault:
		if not stash_positions_v284.has(item):
			var pos: Vector2i = stash_open_v284(item)
			if pos.x>=0:
				stash_positions_v284[item]=pos

func stash_at_v284(page: int,col: int,row: int) -> GhostItemInstance:
	var point: Vector2i = Vector2i(col,page*STASH_ROWS+row)
	for item in stash_positions_v284:
		if Rect2i(stash_positions_v284[item],get_item_size(item)).has_point(point):
			return item
	return null

func stash_placement_v284(item: GhostItemInstance,pos: Vector2i) -> Dictionary:
	if not vault.has(item) or not _grid_bounds_v284(item,pos,STASH_COLS,STASH_ROWS,STASH_PAGES):
		return {"ok":false}
	var hits: Array[GhostItemInstance] = []
	for other in stash_positions_v284:
		if other!=item and _overlap_v284(item,pos,other,stash_positions_v284[other]):
			hits.append(other)
	if hits.is_empty():
		return {"ok":true,"swap":null}
	if hits.size()!=1:
		return {"ok":false}
	var displaced: GhostItemInstance = hits[0]
	var origin: Vector2i = stash_position_v284(item)
	if not _grid_bounds_v284(displaced,origin,STASH_COLS,STASH_ROWS,STASH_PAGES) or _overlap_v284(item,pos,displaced,origin):
		return {"ok":false}
	for other in stash_positions_v284:
		if other!=item and other!=displaced and _overlap_v284(displaced,origin,other,stash_positions_v284[other]):
			return {"ok":false}
	return {"ok":true,"swap":displaced}

func move_stash_v284(item: GhostItemInstance,pos: Vector2i,persist: bool=true) -> bool:
	sync_stash_v284()
	var plan: Dictionary = stash_placement_v284(item,pos)
	if not bool(plan.get("ok",false)):
		return false
	var before: Dictionary = stash_positions_v284.duplicate()
	var displaced: GhostItemInstance = plan.get("swap")
	if displaced!=null:
		stash_positions_v284[displaced]=stash_position_v284(item)
	stash_positions_v284[item]=pos
	if persist and not _commit_inventory_edit():
		stash_positions_v284=before
		return false
	contents_changed.emit()
	return true

func transfer_grid_v284(item: GhostItemInstance,to_stash: bool,pos: Vector2i,persist: bool=true) -> bool:
	if item==null or item.definition==null:
		return false
	sync_stash_v284()
	var old_contents: Array[GhostItemInstance] = contents.duplicate()
	var old_grid: Array[Vector2i] = grid_positions.duplicate()
	var old_vault: Array[GhostItemInstance] = vault.duplicate()
	var old_stash: Dictionary = stash_positions_v284.duplicate()
	var old_equipment: Dictionary = equipment.duplicate()
	var old_display: int = item.exhibition_slot
	if to_stash:
		var index: int = contents.find(item)
		if index<0 or item.definition.item_class=="quest" or vault.size()+unresolved_vault.size()>=VAULT_CAPACITY or not stash_fits_v284(item,pos):
			return false
		if equipment.values().has(index):
			return false
		_remove_item_at(index)
		vault.append(item)
		stash_positions_v284[item]=pos
	else:
		if not vault.has(item) or not _fits(item,pos):
			return false
		vault.erase(item)
		stash_positions_v284.erase(item)
		item.exhibition_slot=-1
		contents.append(item)
		grid_positions.append(pos)
	if persist and not _commit_inventory_edit():
		contents=old_contents
		grid_positions=old_grid
		vault=old_vault
		stash_positions_v284=old_stash
		equipment=old_equipment
		item.exhibition_slot=old_display
		return false
	contents_changed.emit()
	equipment_changed.emit()
	if persist:
		preload("res://scripts/item_foley_v327.gd").play(self,item.definition)
	return true

func move_item_at(index: int, page: int, col: int, row: int) -> bool:
	var item: GhostItemInstance = get_item(index)
	if item == null or not is_backpack_index(index) or page < 0 or page >= GRID_PAGES:
		return false
	var pos: Vector2i = Vector2i(col, page * GRID_ROWS + row)
	if not _fits(item, pos, index):
		return false
	var previous: Vector2i = grid_positions[index]
	grid_positions[index] = pos
	if not _commit_inventory_edit():
		grid_positions[index] = previous
		return false
	contents_changed.emit()
	preload("res://scripts/item_foley_v327.gd").play(self,item.definition)
	return true

# Compact items into the earliest fitting cells without changing their indices.
# Item indices are referenced by equipment slots, sockets, and older saves;
# sorting positions ONLY prevents accidentally changing equipped items.
func sort_backpack() -> bool:
	var ordered: Array[int] = []
	for i in range(contents.size()):
		if is_backpack_index(i):
			ordered.append(i)
	# Large items first, stable item-index tie breaker: deterministic layout.
	ordered.sort_custom(func(a: int, b: int) -> bool:
		var size_a: Vector2i = get_item_size(contents[a])
		var size_b: Vector2i = get_item_size(contents[b])
		var area_a: int = size_a.x * size_a.y
		var area_b: int = size_b.x * size_b.y
		return area_a > area_b if area_a != area_b else a < b
	)
	var placed: Dictionary = {}
	for idx in ordered:
		var item_size: Vector2i = get_item_size(contents[idx])
		var found: bool = false
		for p in range(GRID_PAGES):
			if found:
				break
			for y in range(GRID_ROWS - item_size.y + 1):
				if found:
					break
				for x in range(GRID_COLUMNS - item_size.x + 1):
					var candidate: Vector2i = Vector2i(x, p * GRID_ROWS + y)
					if _sort_position_clear(candidate, item_size, placed):
						placed[idx] = candidate
						found = true
						break
		if not found:
			return false  # Leave the original layout unchanged if it cannot fit.
	var previous: Array[Vector2i] = grid_positions.duplicate()
	for i in ordered:
		grid_positions[i] = placed[i]
	if grid_positions == previous:
		return true
	if not _commit_inventory_edit():
		grid_positions = previous
		return false
	contents_changed.emit()
	return true

func _sort_position_clear(pos: Vector2i, size: Vector2i, placed: Dictionary) -> bool:
	for other_index in placed.keys():
		var other_pos: Vector2i = placed[other_index]
		var other_size: Vector2i = get_item_size(contents[int(other_index)])
		if pos.x < other_pos.x + other_size.x and pos.x + size.x > other_pos.x and pos.y < other_pos.y + other_size.y and pos.y + size.y > other_pos.y:
			return false
	return true

# Exact item transfer for click-to-ground. Preserve rolled affixes and sockets.
func can_drop(index: int) -> bool:
	var item: GhostItemInstance = get_item(index)
	return item != null and item.definition != null and item.definition.item_class != "quest" and not item.collector_locked

func take_item_at(index: int) -> GhostItemInstance:
	last_add_failure=""
	if not can_drop(index):
		return null
	return _commit_removal(index)

func is_palette_lab_active() -> bool:
	return palette_lab_active

# Build the detached sample used by the workshop; no collection mutation.
func make_palette_test_sample(template: GhostItemData,quality: String,seed_value: int=0,uid: String="") -> GhostItemInstance:
	if not OS.is_debug_build() or template==null or template.equip_slot=="hook" or quality not in ["normal","magic","rare","set","unique"]:
		return null
	var item: GhostItemInstance=GhostItemGenerator.create(template,seed_value if seed_value>0 else randi_range(1,2147483646),quality)
	item.apply_cosmetic_uid(uid if GhostCosmeticRNGV152.is_valid_uid(uid) else GhostCosmeticRNGV152.fresh_uid())
	item.stamp_origin("DEBUG PALETTE LAB")
	item.special_effect_v303=0
	item.chrome_v1=false
	item.effect_palette_code_v303=""
	item.birth_roll_code_v1=""
	item.birth_roll_uid_v1=""
	return item

func spawn_palette_test_item(template: GhostItemData,quality: String,equip_now: bool=false,seed_value: int=0,uid: String="",room_id: String="",point: Vector2=Vector2.ZERO,preview_code: String="",preview_tier: int=-1) -> GhostItemInstance:
	last_admin_drop_id=""
	last_add_failure=""
	var item: GhostItemInstance=make_palette_test_sample(template,quality,seed_value,uid)
	if item==null:
		last_add_failure="TEST ITEM UNAVAILABLE"
		return null
	var pos: Vector2i=_first_open(item)
	if pos.x<0:
		if not ground_initialized or not save_block_reason.is_empty() or room_id.is_empty() or not point.is_finite() or item.definition.resource_path.is_empty():
			last_add_failure="NO FITTING SPACE · GROUND UNAVAILABLE"
			return null
		var key: String="admin_"+GhostCosmeticRNGV152.fresh_uid()
		if ground_index_for(key)>=0:
			last_add_failure="TEST DROP ID COLLISION"
			return null
		# The sandbox guard is set BEFORE creating the record. Real saves never
		# receive a test item, even if a ground pickup triggers a transaction.
		palette_lab_active=true
		item.set_debug_palette_preview(preview_code,preview_tier)
		var record: Dictionary=_serialize_item(item,Vector2i(-1,-1))
		record["id"]=key
		record["room"]=room_id
		record["x"]=point.x
		record["y"]=point.y
		if room_id == "lanternhaven":
			record["town_layout"] = 1
		ground_drops.append(record)
		admin_ground_instances[key]=item
		last_admin_drop_id=key
		return item
	palette_lab_active=true
	item.set_debug_palette_preview(preview_code,preview_tier)
	contents.append(item)
	grid_positions.append(pos)
	if equip_now:
		equip_at(contents.size()-1)
	contents_changed.emit()
	equipment_changed.emit()
	return item

func ground_record_item(record: Dictionary) -> GhostItemInstance:
	var key: String=str(record.get("id",""))
	if OS.is_debug_build() and palette_lab_active and admin_ground_instances.has(key):
		return admin_ground_instances[key]
	return _deserialize_item(record)

func add_existing_item(item: GhostItemInstance) -> GhostItemInstance:
	return _commit_acquired_item(item)

func can_destroy(index: int) -> bool:
	var item: GhostItemInstance = get_item(index)
	if item == null or item.definition == null or item.definition.item_class == "quest" or item.collector_locked:
		return false
	for slot in equipment.keys():
		if equipped_index(str(slot)) == index:
			return false
	return true

func destroy_item_at(index: int) -> bool:
	last_add_failure=""
	return can_destroy(index) and _commit_removal(index)!=null

# A finish is ownership, not a reroll or a socket. Consume only after the
# exact dress and exact material can be recorded in the same transaction.
func attach_dress_finish(dress_index: int, component_index: int) -> bool:
	last_add_failure=""
	var dress: GhostItemInstance=get_item(dress_index)
	var component: GhostItemInstance=get_item(component_index)
	if dress==null or dress.get_slot()!="dress" or component==null or dress==component or not is_backpack_index(component_index) or component.collector_locked:
		last_add_failure="SELECT A DRESS AND AN UNLOCKED ESSENCE"
		return false
	var mode: int=GhostItemInstance.dress_finish_for(component.definition)
	if mode==0:
		last_add_failure="THIS ITEM IS NOT A DRESS ESSENCE"
		return false
	if dress.has_dress_finish(mode):
		last_add_failure="FINISH ALREADY ATTACHED · ESSENCE KEPT"
		return false
	var previous: int=dress.dress_finish_unlocks
	var active: int=dress.dress_finish_active
	dress.dress_finish_unlocks |= 1 << (mode-1)
	dress.dress_finish_active=mode
	if _commit_removal(component_index)==null:
		dress.dress_finish_unlocks=previous
		dress.dress_finish_active=active
		return false
	return true

func select_dress_finish(index: int, mode: int) -> bool:
	last_add_failure=""
	var dress: GhostItemInstance=get_item(index)
	if dress==null or not dress.has_dress_finish(mode):
		last_add_failure="FINISH NOT ATTACHED"
		return false
	var previous: int=dress.dress_finish_active
	dress.dress_finish_active=mode
	if not _commit_inventory_edit():
		dress.dress_finish_active=previous
		last_add_failure="SAVE UNAVAILABLE · FINISH UNCHANGED"
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

func socket_at(gear_index: int, component_index: int) -> bool:
	last_add_failure=""
	var gear: GhostItemInstance = get_item(gear_index)
	var component: GhostItemInstance = get_item(component_index)
	if gear == null or component == null or gear_index == component_index:
		return false
	if gear.get_slot() == "none" or gear.sockets <= gear.socketed.size():
		return false
	if component.definition == null or component.collector_locked or component.definition.item_class not in ["gem", "rune"]:
		return false
	return _commit_removal(component_index,gear)!=null

# A destructive edit is not complete until the same inventory file records
# it. Socketing includes both the consumed component and the altered gear.
func _commit_removal(index: int,socket_target: GhostItemInstance=null,ground_record: Dictionary={}) -> GhostItemInstance:
	var item: GhostItemInstance=get_item(index)
	if item==null:
		return null
	var pos: Vector2i=grid_positions[index]
	var previous_equipment: Dictionary=equipment.duplicate()
	if socket_target!=null:
		socket_target.socketed.append({
			"id":item.definition.item_id,"name":item.definition.display_name,
			"stat":item.definition.socket_bonus_id,"value":item.definition.socket_bonus_value
		})
	_remove_item_at(index)
	if not ground_record.is_empty():
		ground_drops.append(ground_record)
	if not _commit_inventory_edit():
		if not ground_record.is_empty():
			ground_drops.pop_back()
		contents.insert(index,item)
		grid_positions.insert(index,pos)
		equipment=previous_equipment
		if socket_target!=null:
			socket_target.socketed.pop_back()
		last_add_failure="SAVE UNAVAILABLE · TREASURE UNCHANGED"
		return null
	contents_changed.emit()
	equipment_changed.emit()
	return item

func _remove_item_at(index: int) -> void:
	contents.remove_at(index)
	grid_positions.remove_at(index)
	for slot in equipment.keys():
		var old: int = equipped_index(str(slot))
		equipment[slot] = -1 if old == index else (old - 1 if old > index else old)

func get_stat_total(stat: String) -> float:
	var total: float = PROGRESSION.bonus(stat,skill_ranks)
	var set_count: int=0
	if stat=="hook_range_pct":
		total+=10.0*hook_rank
	elif stat=="hook_pull_pct":
		total+=8.0*hook_rank
	for slot in equipment.keys():
		var item: GhostItemInstance = get_equipped(str(slot))
		if item != null:
			total += float(item.all_stats().get(stat, 0.0))
			if SET_BONUSES.qualifies(item):
				set_count+=1
	return total+SET_BONUSES.bonus(stat,set_count)

# Ground ownership shares the backpack/vault transaction. The world node
# is only a view of this record; it cannot independently mint a pickup.
func ground_index_for(key: String) -> int:
	if key.is_empty():
		return -1
	for i in range(ground_drops.size()):
		if str(ground_drops[i].get("id",""))==key:
			return i
	return -1

func drop_to_ground(index: int,key: String,room_id: String,point: Vector2) -> GhostItemInstance:
	last_add_failure=""
	if not ground_initialized or not save_block_reason.is_empty():
		last_add_failure="GROUND SAVE UNAVAILABLE · TREASURE UNCHANGED"
		return null
	if not can_drop(index) or key.is_empty() or room_id.is_empty() or not point.is_finite() or ground_index_for(key)>=0:
		last_add_failure="INVALID OR PROTECTED GROUND TRANSFER"
		return null
	var item: GhostItemInstance=get_item(index)
	if item.definition.resource_path.is_empty():
		return null
	var record: Dictionary=_serialize_item(item,Vector2i(-1,-1))
	record["id"]=key
	record["room"]=room_id
	record["x"]=point.x
	record["y"]=point.y
	if room_id == "lanternhaven":
		record["town_layout"] = 1
	return _commit_removal(index,null,record)

# One atomic chest claim: the pickup flag and exact floor item are saved together.
func claim_chest_ground(template: GhostItemData,key: String,seed: int,quality: String,room_id: String,point: Vector2) -> GhostItemInstance:
	last_add_failure=""
	if not ground_initialized or not save_block_reason.is_empty() or template==null or key.is_empty() or room_id.is_empty() or not point.is_finite() or has_collected(key):
		last_add_failure="GROUND SAVE UNAVAILABLE OR CACHE ALREADY OPENED"
		return null
	template=_resolve_socketable_loot_template(template,seed)
	if template.unique:
		var owned: bool=has_item(template.item_id)
		for stored in vault:
			if stored.definition!=null and stored.definition.item_id==template.item_id:
				owned=true
		for record in ground_drops:
			if str(record.get("resource",""))==template.resource_path:
				owned=true
		if owned:
			last_add_failure="UNIQUE ITEM ALREADY OWNED OR ON GROUND"
			return null
	var item: GhostItemInstance=generate_find(template,seed,quality,room_id)
	if item==null or item.definition.resource_path.is_empty():
		return null
	var drop_id: String="chest_"+key
	if ground_index_for(drop_id)>=0:
		return null
	var record: Dictionary=_serialize_item(item,Vector2i(-1,-1))
	record["id"]=drop_id
	record["room"]=room_id
	record["x"]=point.x
	record["y"]=point.y
	if room_id == "lanternhaven":
		record["town_layout"] = 1
	ground_drops.append(record)
	collected_pickups[key]=true
	if not _commit_inventory_edit():
		ground_drops.pop_back()
		collected_pickups.erase(key)
		last_add_failure="SAVE UNAVAILABLE · CACHE UNCHANGED"
		return null
	return item

func collect_ground(key: String,room_id: String) -> GhostItemInstance:
	last_add_failure=""
	if not ground_initialized or not save_block_reason.is_empty():
		last_add_failure="GROUND SAVE UNAVAILABLE · TREASURE NOT COLLECTED"
		return null
	var index: int=ground_index_for(key)
	if index<0 or str(ground_drops[index].get("room",""))!=room_id:
		last_add_failure="GROUND TREASURE UNAVAILABLE"
		return null
	var item: GhostItemInstance=ground_record_item(ground_drops[index])
	if item==null:
		last_add_failure="TREASURE RESOURCE UNAVAILABLE · RECORD PRESERVED"
		return null
	var acquired: GhostItemInstance=_commit_acquired_item(item,"",index)
	if acquired!=null:
		admin_ground_instances.erase(key)
	return acquired

# Validate the complete legacy payload before accepting any of its records.
# Missing resource files are retained as records, not silently deleted.
static func valid_ground_records(raw: Variant) -> bool:
	if not raw is Array:
		return false
	var seen: Dictionary={}
	for entry in raw:
		if not entry is Dictionary:
			return false
		var key: String=str(entry.get("id",""))
		var room_id: String=str(entry.get("room",""))
		if not entry.get("id") is String or not entry.get("room") is String or not entry.get("resource") is String or key.is_empty() or seen.has(key) or room_id.is_empty() or not str(entry.get("resource","")).begins_with("res://"):
			return false
		for axis in ["x","y"]:
			var v: Variant=entry.get(axis)
			if not (v is float or v is int) or not is_finite(float(v)):
				return false
		seen[key]=true
	return true

# Old two-file saves could already contain a duplicate after a crash.
# A matching valid cosmetic/birth UID is suspicious, not ownership proof.
# Stop and preserve both files instead of guessing which copy to delete.
func _legacy_ground_conflict(raw: Array) -> bool:
	var seen: Dictionary={}
	var owned: Array=[]
	for item in contents:
		owned.append({"cosmetic_uid":item.cosmetic_uid,"birth_roll_uid_v1":item.birth_roll_uid_v1})
	for item in vault:
		owned.append({"cosmetic_uid":item.cosmetic_uid,"birth_roll_uid_v1":item.birth_roll_uid_v1})
	owned.append_array(unresolved_backpack)
	owned.append_array(unresolved_vault)
	for record in owned:
		for field in ["cosmetic_uid","birth_roll_uid_v1"]:
			var uid: String=str(record.get(field,""))
			if GhostCosmeticRNGV152.is_valid_uid(uid):
				seen[uid]=true
	for record in raw:
		var local: Dictionary={}
		for field in ["cosmetic_uid","birth_roll_uid_v1"]:
			var uid: String=str(record.get(field,""))
			if GhostCosmeticRNGV152.is_valid_uid(uid):
				if seen.has(uid):
					return true
				local[uid]=true
		seen.merge(local)
	return false

func import_legacy_ground(raw: Variant) -> bool:
	if ground_initialized:
		return true
	if not valid_ground_records(raw) or _legacy_ground_conflict(raw):
		return false
	ground_drops.clear()
	for record in raw:
		ground_drops.append(record.duplicate(true))
	ground_initialized=true
	return true

func _load_legacy_ground(source: String) -> bool:
	if ground_initialized:
		return true
	if not FileAccess.file_exists(LEGACY_GROUND_FILE):
		return import_legacy_ground([])
	var file: FileAccess=FileAccess.open(LEGACY_GROUND_FILE,FileAccess.READ)
	if file==null:
		return false
	var parsed: Variant=JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or int(parsed.get("version",0))!=1 or not import_legacy_ground(parsed.get("drops")):
		return false
	# Keep the old ground file untouched. Back up the current inventory
	# before its first format-changing write, including grid migrations.
	if source==SAVE_FILE and FileAccess.file_exists(source):
		migration_backup_source=source
		if migration_backup_tag != ".pre-single-backpack":
			migration_backup_tag=".pre-ground"
	if not save_game():
		return false
	return true

func _build_save_data() -> Dictionary:
	var saved_items: Array[Dictionary] = []
	for i in range(contents.size()):
		var item: GhostItemInstance = contents[i]
		if item.definition == null or item.definition.resource_path.is_empty():
			continue
		var pos: Vector2i = get_position(i)
		saved_items.append(_serialize_item(item, pos))
	sync_stash_v284()
	var saved_vault: Array[Dictionary] = unresolved_vault.duplicate(true)
	for item in vault:
		saved_vault.append(_serialize_item(item, stash_position_v284(item)))
	var data: Dictionary={"items": saved_items, "equipment": equipment.duplicate(true), "collected": collected_pickups.duplicate(true), "grid_rows": GRID_ROWS, "grid_columns": GRID_COLUMNS, "grid_pages": GRID_PAGES, "backpack_layout_v1": BACKPACK_LAYOUT_VERSION, "vault": saved_vault, "unresolved_backpack": unresolved_backpack.duplicate(true), "codex_discoveries": codex_discoveries.duplicate(true), "rainbow_balance": rainbow_balance}
	data["moonrose_hook_finish_v325"]=hook_finish
	data["bound_lantern_rank"]=lantern_rank
	data["bound_hook_rank"]=hook_rank
	data["archery_best_streak"]=archery_best_streak
	data["chaos"]=chaos
	data["chaos_road_cycle"]=chaos_road_cycle
	data["chaos_road_next_at"]=chaos_road_next_at
	data["chaos_town_cycle"]=chaos_town_cycle
	data["chaos_town_next_at"]=chaos_town_next_at
	data["character_xp"]=character_xp
	data["skill_ranks"]=skill_ranks.duplicate()
	data["iron_v340"] = iron_v340
	data["ash_v340"] = ash_v340
	if ground_initialized:
		data["ground_drops"]=ground_drops.duplicate(true)
	return data

# Local transactions need a successful in-memory commit while testing.
# Keep the actual disk-write API false in the sandbox; only edit callers
# may acknowledge a session-local commit, never a durable save.
func _commit_inventory_edit() -> bool:
	return true if OS.is_debug_build() and palette_lab_active else save_game()

func save_game() -> bool:
	if palette_lab_active:
		return false
	if not save_block_reason.is_empty():
		return false
	if not _backup_migration_source():
		save_block_reason = "Could not back up old inventory; original save preserved."
		push_warning(save_block_reason)
		return false
	var data: Dictionary = _build_save_data()
	var temporary: String = SAVE_FILE + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return false
	# Backpack and vault share one atomic save, so moving an item cannot
	# save only one side of the transfer.
	return DirAccess.rename_absolute(temporary, SAVE_FILE) == OK

func _serialize_item(item: GhostItemInstance, pos: Vector2i) -> Dictionary:
	return {
		"resource": item.definition.resource_path, "seed": item.item_seed,
		"quality": item.quality, "socketed": item.socketed.duplicate(true),
		"dress_finish_unlocks": item.dress_finish_unlocks if item.get_slot()=="dress" else 0,
		"dress_finish_active": item.dress_finish(),
		"grid_x": pos.x, "grid_y": pos.y,
		"palette_index": item.palette_index,
		"decoration_index": item.decoration_index,
		"weapon_base_index": item.weapon_base_index,
		"weapon_gradient_index": item.weapon_gradient_index,
		"weapon_detail_a_index": item.weapon_detail_a_index,
		"weapon_detail_b_index": item.weapon_detail_b_index,
		"weapon_fx_style_index": item.weapon_fx_style_index,
		"weapon_fx_color_index": item.weapon_fx_color_index,
		"weapon_fx_accent_index": item.weapon_fx_accent_index,
		"weapon_fx_trail_index": item.weapon_fx_trail_index,
		"wand_cast_style_index": item.wand_cast_style_index,
		"weapon_impact_style_index": item.weapon_impact_style_index,
		"wand_lance_index": item.wand_lance_index,
		"bow_element_index": item.bow_element_index,
		"bow_formation_index": item.bow_formation_index,
		"bow_glow_index": item.bow_glow_index,
		"bow_trail_index": item.bow_trail_index,
		"bow_detail_index": item.bow_detail_index,
		"eye_style_override": item.eye_style_override,
		"eye_palette_override": item.eye_palette_override,
		"glow_level_override": item.glow_level_override,
		"rainbow_skin": item.rainbow_skin,
		"chrome_v1": item.has_chrome(),
		"bow_glow_mode_override": item.bow_glow_mode_override,
		"bow_projectile_style_override": item.bow_projectile_style_override,
		"cosmetic_seed": item.cosmetic_seed,
		"cosmetic_uid": item.cosmetic_uid,
		"gradient_version": item.gradient_version,
		"birth_roll_code_v1": item.birth_roll_code_v1,
		"birth_roll_uid_v1": item.birth_roll_uid_v1,
		"rare_visual_mod": item.rare_visual_mod,
		"special_effect_v303": item.special_effect_v303,
		"effect_palette_code_v303": item.effect_palette_code_v303,
		"saved_cosmetic_looks": item.saved_cosmetic_looks.duplicate(true),
		"collector_favorite": item.collector_favorite, "collector_locked": item.collector_locked, "exhibition_slot": item.exhibition_slot, "origin_room": item.origin_room, "regional_rank": item.regional_rank,
		"ethereal": item.ethereal, "durability": item.durability, "max_durability": item.max_durability,
		"rolled_stat": item.stat_value, "rolled_affixes": item.affixes.duplicate(true), "rolled_sockets": item.sockets,
		"weapon_mod_v250": item.weapon_mod,
		"forge_rank_v334": item.forge_rank_v334 if item.get_slot() == "sword" else 0
	}

# Preserve the pre-migration file before writing a changed grid format.
# Use a new backup name rather than replacing an older recovery copy.
func _backup_migration_source() -> bool:
	if migration_backup_source.is_empty():
		return true
	var backup: String = migration_backup_source + migration_backup_tag + ".bak"
	var suffix: int = 0
	while FileAccess.file_exists(backup):
		suffix += 1
		backup = migration_backup_source + migration_backup_tag + ".%d.bak" % suffix
		if suffix >= 1000:
			return false
	if DirAccess.copy_absolute(migration_backup_source, backup) != OK:
		return false
	migration_backup_source = ""
	migration_backup_tag=".pre-grid6"
	return true

func has_saved_inventory() -> bool:
	return FileAccess.file_exists(SAVE_FILE) or FileAccess.file_exists(LEGACY_SAVE_FILE) or FileAccess.file_exists(LEGACY_GROUND_FILE)

func load_game() -> void:
	var source: String = SAVE_FILE if FileAccess.file_exists(SAVE_FILE) else LEGACY_SAVE_FILE
	if not FileAccess.file_exists(source):
		if not _load_legacy_ground(source):
			save_block_reason="Legacy ground loot needs recovery; original files preserved. Saving disabled."
		return
	var file: FileAccess = FileAccess.open(source, FileAccess.READ)
	if file == null:
		save_block_reason = "Inventory save could not be opened; saving disabled."
		push_warning(save_block_reason)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var migrate: bool = parsed is Dictionary and int(parsed.get("backpack_layout_v1",0)) < BACKPACK_LAYOUT_VERSION
	if not parsed is Dictionary or not _restore_save_data(parsed,migrate):
		save_block_reason = "Inventory save is invalid; original file preserved. Saving disabled."
		push_warning(save_block_reason)
		return
	save_block_reason = ""
	if migrate and source == SAVE_FILE:
		migration_backup_source=source
		migration_backup_tag=".pre-single-backpack"
	var imports_ground: bool=not ground_initialized and FileAccess.file_exists(LEGACY_GROUND_FILE)
	if not _load_legacy_ground(source):
		save_block_reason="Legacy ground loot needs recovery; original files preserved. Saving disabled."
		push_warning(save_block_reason)
		return
	if not imports_ground and (migrate or source == LEGACY_SAVE_FILE or int(parsed.get("grid_rows", 4)) != GRID_ROWS):
		# Legacy v1 stays intact even after the v2 file is created.
		if source == SAVE_FILE:
			migration_backup_source = source
		if not save_game():
			save_block_reason="Backpack migration could not be saved; original collection preserved. Saving disabled."

# Validate before touching live state. Reject malformed containers instead
# of quietly rewriting a partial collection over the original file.
func _restore_save_data(data: Dictionary, migrate_legacy: bool = false) -> bool:
	if not data.has("items"):
		return false
	for key in ["items", "vault", "unresolved_backpack"]:
		var records: Variant = data.get(key, [])
		if not records is Array:
			return false
		for record in records:
			if not record is Dictionary:
				return false
	for key in ["equipment", "collected"]:
		if not data.get(key, {}) is Dictionary:
			return false
	if data.has("ground_drops") and not valid_ground_records(data["ground_drops"]):
		return false
	hook_finish=clampi(int(data.get("moonrose_hook_finish_v325",0)),0,HOOK_FINISH_NAMES.size()-1)
	lantern_rank=clampi(int(data.get("bound_lantern_rank",0)),0,TOOL_MAX_RANK)
	hook_rank=clampi(int(data.get("bound_hook_rank",0)),0,TOOL_MAX_RANK)
	archery_best_streak=clampi(int(data.get("archery_best_streak",0)),0,1000000)
	chaos=CHAOS_RULES.restored(data.get("chaos",0))
	chaos_road_cycle = CHAOS_RULES.bounded_int(data.get("chaos_road_cycle", 0), 1000000000)
	# If system time was reset, never strand a save indefinitely.
	var now: int = int(Time.get_unix_time_from_system())
	chaos_road_next_at = CHAOS_RULES.bounded_int(data.get("chaos_road_next_at", 0), now + CHAOS_RESCUE_COOLDOWN)
	chaos_town_cycle = CHAOS_RULES.bounded_int(data.get("chaos_town_cycle", 0), 1000000000)
	chaos_town_next_at = CHAOS_RULES.bounded_int(data.get("chaos_town_next_at", 0), now + CHAOS_TOWN_COOLDOWN)
	if not data.has("chaos_town_cycle") and (data.get("collected", {}) as Dictionary).has("chaos:animal_death:lanternhaven_hare_01"):
		chaos_town_cycle = 1
	if not data.has("chaos_road_cycle"):
		var old_events: Dictionary = data.get("collected", {})
		if old_events.has("chaos:animal_rescue:westwood_trapped_hare_01") or old_events.has("chaos:animal_death:westwood_trapped_hare_01"):
			chaos_road_cycle = 1
	character_xp=clampi(int(data.get("character_xp",0)),0,PROGRESSION.threshold(PROGRESSION.MAX_LEVEL))
	skill_ranks=PROGRESSION.restore_ranks(data.get("skill_ranks",{}),character_xp)
	ground_initialized=data.has("ground_drops")
	ground_drops.clear()
	for record in data.get("ground_drops",[]):
		ground_drops.append(record.duplicate(true))
	codex_discoveries = CODEX.restore(data.get("codex_discoveries", []))
	rainbow_balance = clampi(int(data.get("rainbow_balance", 0)), 0, 1000000)
	iron_v340 = clampi(int(data.get("iron_v340", 0)), 0, MATERIAL_CAP_V340)
	ash_v340 = clampi(int(data.get("ash_v340", 0)), 0, MATERIAL_CAP_V340)
	contents.clear()
	grid_positions.clear()
	for slot in equipment.keys():
		equipment[slot] = -1
	unresolved_backpack.clear()
	var restored_indices: Dictionary = {}
	var saved_items: Array = data.get("items", [])
	var saved_grid_rows: int = maxi(1, int(data.get("grid_rows", 4)))
	var saved_equipment: Dictionary = data.get("equipment", {})
	var equipped_indices: Dictionary = {}
	for slot in equipment.keys():
		var idx: int = int(saved_equipment.get(slot,-1))
		if idx>=0 and idx<saved_items.size():
			equipped_indices[idx]=true
	var order: Array[int] = []
	# Reserve space for worn equipment first; leave quest objects in bag.
	if migrate_legacy:
		for i in range(saved_items.size()):
			if equipped_indices.has(i):
				order.append(i)
	for i in range(saved_items.size()):
		if not migrate_legacy or not equipped_indices.has(i):
			order.append(i)
	var deferred_stash: Array[Dictionary] = []
	for saved_index in order:
		var saved: Dictionary = saved_items[saved_index]
		var item: GhostItemInstance = _deserialize_item(saved)
		if item != null:
			item.exhibition_slot = -1
			var slot: String = item.get_slot()
			var worn: bool = equipment.has(slot) and int(saved_equipment.get(slot,-1)) == saved_index and not item.is_broken()
			if worn:
				restored_indices[saved_index] = contents.size()
				equipment[slot] = contents.size()
				contents.append(item)
				grid_positions.append(EQUIPPED_POSITION)
				continue
			if migrate_legacy and not equipped_indices.has(saved_index) and item.definition.item_class!="quest":
				deferred_stash.append({"item":item,"record":saved})
				continue
			var wanted: Vector2i = Vector2i(int(saved.get("grid_x", -1)), int(saved.get("grid_y", -1)))
			if wanted.y >= 0 and saved_grid_rows != GRID_ROWS:
				var old_page: int = int(floor(float(wanted.y) / float(saved_grid_rows)))
				wanted.y = old_page * GRID_ROWS + posmod(wanted.y, saved_grid_rows)
			var pos: Vector2i = wanted if _fits(item, wanted) else _first_open(item)
			if pos.x >= 0:
				restored_indices[saved_index] = contents.size()
				contents.append(item)
				grid_positions.append(pos)
				continue
		# Preserve the exact record, including fields this build cannot read.
		unresolved_backpack.append(saved.duplicate(true))
	# Retry records from earlier launches after normal backpack items. Never
	# evict a live item or auto-equip a previously inaccessible weapon.
	for saved in data.get("unresolved_backpack", []):
		var item: GhostItemInstance = _deserialize_item(saved)
		if item != null:
			if migrate_legacy and item.definition.item_class!="quest":
				item.exhibition_slot=-1
				deferred_stash.append({"item":item,"record":saved})
				continue
			var pos: Vector2i = _first_open(item)
			if pos.x >= 0:
				item.exhibition_slot = -1
				contents.append(item)
				grid_positions.append(pos)
				continue
		unresolved_backpack.append(saved.duplicate(true))
	vault.clear()
	stash_positions_v284.clear()
	unresolved_vault.clear()
	for saved in data.get("vault", []):
		var stored: GhostItemInstance = _deserialize_item(saved)
		if stored == null:
			unresolved_vault.append(saved.duplicate(true))
		else:
			vault.append(stored)
			var wanted: Vector2i = Vector2i(int(saved.get("grid_x",-1)),int(saved.get("grid_y",-1)))
			if stash_fits_v284(stored,wanted):
				stash_positions_v284[stored]=wanted
	sync_stash_v284()
	# Preserve all original stash contents before adding legacy backpack
	# treasures. Unplaceable records stay in the existing recovery stream.
	for pending in deferred_stash:
		var item: GhostItemInstance = pending["item"]
		var pos: Vector2i = stash_open_v284(item) if vault.size()+unresolved_vault.size()<VAULT_CAPACITY else Vector2i(-1,-1)
		if pos.x>=0:
			vault.append(item)
			stash_positions_v284[item]=pos
		else:
			unresolved_backpack.append(pending["record"].duplicate(true))
	_normalize_exhibition()
	collected_pickups.clear()
	for key in (data.get("collected", {}) as Dictionary).keys():
		collected_pickups[str(key)] = true
	contents_changed.emit()
	equipment_changed.emit()
	return true

func recovery_notice() -> String:
	if palette_lab_active:
		return "PALETTE LAB · UNSAVED SESSION · RELAUNCH TO RESTORE"
	if not save_block_reason.is_empty():
		return save_block_reason
	if not unresolved_backpack.is_empty():
		return "%d item(s) safely held for recovery. Free storage space, restore missing resources, then reload." % unresolved_backpack.size()
	return ""

func _deserialize_item(saved: Dictionary) -> GhostItemInstance:
	var path: String = str(saved.get("resource", ""))
	if not path.begins_with("res://") or not ResourceLoader.exists(path):
		return null
	var definition: GhostItemData = load(path) as GhostItemData
	if definition == null or definition.equip_slot=="hook":
		return null
	var item: GhostItemInstance = GhostItemGenerator.create(definition, int(saved.get("seed", 0)), str(saved.get("quality", "normal")))
	if item.get_slot()=="dress":
		item.dress_finish_unlocks=int(saved.get("dress_finish_unlocks",0)) & 15
		item.dress_finish_active=int(saved.get("dress_finish_active",0))
		item.dress_finish_active=item.dress_finish()
	item.weapon_mod = preload("res://scripts/weapon_mods_v250.gd").sanitize(str(saved.get("weapon_mod_v250", "")), definition.equip_slot, definition.weapon_style, item.quality)
	item.forge_rank_v334 = clampi(int(saved.get("forge_rank_v334", 0)), 0, item.MAX_FORGE_RANK_V334) if item.get_slot() == "sword" else 0
	# v1/v2 saves lack these keys: retain deterministic roll defaults.
	item.palette_index = clampi(int(saved.get("palette_index", item.palette_index)), 0, 5)
	item.decoration_index = clampi(int(saved.get("decoration_index", item.decoration_index)), 0, 3)
	item.weapon_base_index = clampi(int(saved.get("weapon_base_index", item.weapon_base_index)), -1, 5)
	item.weapon_gradient_index = clampi(int(saved.get("weapon_gradient_index", item.weapon_gradient_index)), 0, 5)
	item.weapon_detail_a_index = clampi(int(saved.get("weapon_detail_a_index", item.weapon_detail_a_index)), 0, 3)
	item.weapon_detail_b_index = clampi(int(saved.get("weapon_detail_b_index", item.weapon_detail_b_index)), 0, 3)
	# A v1.12 save has no effect keys; seeded fallback remains stable.
	item.weapon_fx_style_index = clampi(int(saved.get("weapon_fx_style_index", item.weapon_fx_style_index)), -1, GhostWeaponFXLibrary.motif_limit(item.quality) - 1)
	item.weapon_fx_color_index = clampi(int(saved.get("weapon_fx_color_index", item.weapon_fx_color_index)), -1, GhostWeaponFXLibrary.PAINT.size() - 1)
	item.weapon_fx_accent_index = clampi(int(saved.get("weapon_fx_accent_index", item.weapon_fx_accent_index)), -1, GhostWeaponFXLibrary.PAINT.size() - 1)
	item.weapon_fx_trail_index = clampi(int(saved.get("weapon_fx_trail_index", item.weapon_fx_trail_index)), -1, GhostWeaponFXLibrary.trail_limit(item.quality) - 1)
	item.wand_cast_style_index = clampi(int(saved.get("wand_cast_style_index", item.wand_cast_style_index)), -1, GhostWeaponFXLibrary.form_limit(item.quality) - 1)
	item.weapon_impact_style_index = clampi(int(saved.get("weapon_impact_style_index", item.weapon_impact_style_index)), -1, GhostWeaponFXLibrary.impact_limit(item.quality) - 1)
	item.wand_lance_index = clampi(int(saved.get("wand_lance_index", item.wand_lance_index)), -1, 1)
	# For pre-v1.38 saves, generator rolls the same stable bow imprint.
	item.bow_element_index = clampi(int(saved.get("bow_element_index", item.bow_element_index)), -1, 3)
	item.bow_formation_index = clampi(int(saved.get("bow_formation_index", item.bow_formation_index)), -1, 1)
	item.bow_glow_index = clampi(int(saved.get("bow_glow_index", item.bow_glow_index)), -1, 9)
	item.bow_trail_index = clampi(int(saved.get("bow_trail_index", item.bow_trail_index)), -1, 5)
	item.bow_detail_index = clampi(int(saved.get("bow_detail_index", item.bow_detail_index)), -1, 4)
	# New cosmetic-only fields are optional: legacy eye items remain unchanged.
	item.eye_style_override = clampi(int(saved.get("eye_style_override", -1)), -1, 3)
	item.eye_palette_override = clampi(int(saved.get("eye_palette_override", -1)), -1, 5)
	# Optional v2.16 cosmetic preferences. Missing keys mean Natural.
	item.glow_level_override = clampi(int(saved.get("glow_level_override", -1)), -1, 7)
	item.rainbow_skin = bool(saved.get("rainbow_skin", false))
	item.bow_glow_mode_override = clampi(int(saved.get("bow_glow_mode_override", -1)), -1, 3)
	item.bow_projectile_style_override = clampi(int(saved.get("bow_projectile_style_override", -1)), -1, 8)
	# These keys are optional: old saves preserve their exact appearance.
	item.cosmetic_seed = int(saved.get("cosmetic_seed", -1))
	# Old saves without an ID retain their original seed-derived visual look.
	item.cosmetic_uid = str(saved.get("cosmetic_uid", ""))
	item.gradient_version = clampi(int(saved.get("gradient_version", 1)), 1, 2)
	item.rare_visual_mod = int(saved.get("rare_visual_mod", -1))
	var birth_code: String = str(saved.get("birth_roll_code_v1", ""))
	var birth_uid: String = str(saved.get("birth_roll_uid_v1", ""))
	if ROLL_CODE_V1931.valid_code(birth_code) and GhostCosmeticRNGV152.is_valid_uid(birth_uid):
		item.birth_roll_code_v1 = birth_code
		item.birth_roll_uid_v1 = birth_uid
	item.saved_cosmetic_looks.clear()
	var saved_looks: Variant = saved.get("saved_cosmetic_looks", [])
	if saved_looks is Array:
		for look in saved_looks:
			if look is Dictionary and look.has("seed") and item.saved_cosmetic_looks.size() < 16:
				item.saved_cosmetic_looks.append((look as Dictionary).duplicate(true))
	# Preserve the actual generated rolls: random-quality generation consumes
	# an extra RNG draw compared with forced-quality reconstruction.
	if saved.has("rolled_stat"):
		item.stat_value = snappedf(float(saved["rolled_stat"]), 0.1)
	if saved.get("rolled_affixes") is Array:
		item.affixes.clear()
		for affix in saved["rolled_affixes"]:
			if affix is Dictionary:
				var restored_affix: Dictionary = affix.duplicate(true)
				# Generated affixes are quantized to tenths. JSON decimal parsing
				# can otherwise differ by a floating-point bit from snappedf.
				restored_affix["value"] = snappedf(float(affix.get("value", 0.0)), 0.1)
				item.affixes.append(restored_affix)
	if saved.has("rolled_sockets"):
		item.sockets = clampi(int(saved["rolled_sockets"]), 0, definition.max_sockets)
	for jewel in saved.get("socketed", []):
		if jewel is Dictionary and item.socketed.size() < item.sockets:
			item.socketed.append(jewel.duplicate(true))
	item.collector_favorite = bool(saved.get("collector_favorite", false))
	item.collector_locked = bool(saved.get("collector_locked", false))
	item.exhibition_slot = clampi(int(saved.get("exhibition_slot", -1)), -1, EXHIBITION_CAPACITY - 1)
	item.origin_room = str(saved.get("origin_room", ""))
	item.regional_rank = clampi(int(saved.get("regional_rank", 0)), 0, 3)
	item.ethereal = bool(saved.get("ethereal", false)) and item.supports_ethereal()
	item.max_durability = clampi(int(saved.get("max_durability", 80)), 1, 140) if item.ethereal else 0
	item.durability = clampi(int(saved.get("durability", item.max_durability)), 0, item.max_durability)
	item.restore_special_effect(saved)
	item.restore_chrome(saved)
	return item

# Explicit developer-requested test delivery. The vault is preferred, and
# the item and its claim flag are committed together through the atomic save.
const RELIC_DELIVERY_V282: Array[String] = [
	"seraph_reaper_v292",
	"ivory_duelist_rapier_v286",
	"nightglass_rapier_v286",
	"rosehook_bearded_axe_v286",
	"ossuary_poleaxe_v286",
	"cathedral_rapier_v283",
	"moonneedle_rapier_v283",
	"briar_hatchet_v283",
	"gravecleaver_axe_v283",
	"gallows_greataxe_v283",
	"silkglass_dirk_v276",
	"bellthorn_lance_v276",
	"frostveil_bow_v277",
	"mourning_star_crossbow_v277",
	"hollowbell_maul_v277",
	"ivory_misericorde_v233",
	"reliquary_knife_v238",
	"mourning_longsword",
	"moonveil_grandblade",
	"vesper_rapier",
	"lunar_vigil_halberd",
	"moonlace_dual_daggers_v173",
	"mourninglace_dual_daggers_v231",
	"gloamrose_dual_swords_v174",
	"cathedral_dual_swords_v233",
	"vesperthorn_dual_swords_v231",
	"rosemirror_twinblade_v170",
	"cathedral_thorn_twinblade_v231",
	"widowglass_twinblade_v231"
]

func _has_unique_relic_v282(template: GhostItemData) -> bool:
	for item in contents:
		if item!=null and item.definition!=null and item.definition.item_id==template.item_id and (item.quality=="unique" or item.definition.unique):
			return true
	for item in vault:
		if item!=null and item.definition!=null and item.definition.item_id==template.item_id and (item.quality=="unique" or item.definition.unique):
			return true
	for records in [unresolved_vault,unresolved_backpack]:
		for record in records:
			if str(record.get("resource",""))==template.resource_path and str(record.get("quality",""))=="unique":
				return true
	return false

const FORGE_RECOVERY_V293: Array[String] = [
	"briar_hatchet_v283", "gravecleaver_axe_v283", "gallows_greataxe_v283",
	"rosehook_bearded_axe_v286", "ossuary_poleaxe_v286", "seraph_reaper_v292"
]

func recover_forge_v293(persist: bool = true) -> Dictionary:
	return deliver_relic_samples_v282(persist,FORGE_RECOVERY_V293,"v293_forge_recovery_",293100)

func deliver_relic_samples_v282(persist: bool = true, ids: Array[String] = RELIC_DELIVERY_V282, key_prefix: String = "v282_relic_delivery_", seed_base: int = 282100) -> Dictionary:
	var result: Dictionary = {"vault":0,"backpack":0,"pending":0,"existing":0,"saved":true}
	if not save_block_reason.is_empty():
		result["saved"]=false
		return result
	var old_vault: int = vault.size()
	var old_contents: int = contents.size()
	var old_positions: int = grid_positions.size()
	var old_stash_positions: Dictionary = stash_positions_v284.duplicate()
	var added_flags: Array[String] = []
	for i in range(ids.size()):
		var id: String = ids[i]
		var key: String = key_prefix+id
		if has_collected(key):
			continue
		var template: GhostItemData = load("res://items/"+id+".tres") as GhostItemData
		if template==null:
			result["pending"]+=1
			continue
		if _has_unique_relic_v282(template):
			collected_pickups[key]=true
			added_flags.append(key)
			result["existing"]+=1
			continue
		var item: GhostItemInstance = generate_find(template,seed_base+i,"unique")
		if item==null:
			result["pending"]+=1
			continue
		sync_stash_v284()
		var stash_pos: Vector2i = stash_open_v284(item)
		if vault.size()+unresolved_vault.size()<VAULT_CAPACITY and stash_pos.x>=0:
			vault.append(item)
			stash_positions_v284[item]=stash_pos
			result["vault"]+=1
		else:
			var position: Vector2i = _first_open(item)
			if position.x<0:
				result["pending"]+=1
				continue
			contents.append(item)
			grid_positions.append(position)
			result["backpack"]+=1
		collected_pickups[key]=true
		added_flags.append(key)
	if added_flags.is_empty():
		return result
	if persist and not _commit_inventory_edit():
		vault.resize(old_vault)
		contents.resize(old_contents)
		grid_positions.resize(old_positions)
		stash_positions_v284=old_stash_positions
		for key in added_flags:
			collected_pickups.erase(key)
		result["pending"]+=int(result["vault"])+int(result["backpack"])
		result["vault"]=0
		result["backpack"]=0
		result["saved"]=false
		return result
	contents_changed.emit()
	return result

# The town UI checks access. Commit all fitting transfers together.
func store_all_backpack_v1(preferred_page: int = -1) -> Dictionary:
	sync_stash_v284()
	var previous_contents: Array[GhostItemInstance] = contents.duplicate()
	var previous_grid: Array[Vector2i] = grid_positions.duplicate()
	var previous_vault: Array[GhostItemInstance] = vault.duplicate()
	var previous_stash: Dictionary = stash_positions_v284.duplicate()
	var previous_equipment: Dictionary = equipment.duplicate()
	var moved: int = 0
	var blocked: int = 0
	for index in range(contents.size()-1,-1,-1):
		var item: GhostItemInstance = contents[index]
		if item == null or item.definition == null or item.definition.item_class == "quest" or equipment.values().has(index):
			continue
		if vault.size()+unresolved_vault.size() >= VAULT_CAPACITY:
			blocked+=1
			continue
		var pos: Vector2i = stash_open_v284(item,preferred_page) if preferred_page>=0 else Vector2i(-1,-1)
		if pos.x<0:
			pos=stash_open_v284(item)
		if pos.x<0:
			blocked+=1
			continue
		_remove_item_at(index)
		vault.append(item)
		stash_positions_v284[item]=pos
		moved+=1
	if moved==0:
		return {"ok":true,"moved":0,"blocked":blocked}
	if not _commit_inventory_edit():
		contents=previous_contents
		grid_positions=previous_grid
		vault=previous_vault
		stash_positions_v284=previous_stash
		equipment=previous_equipment
		return {"ok":false,"moved":0,"blocked":blocked}
	contents_changed.emit()
	equipment_changed.emit()
	return {"ok":true,"moved":moved,"blocked":blocked}

func vault_store(index: int, persist: bool = true) -> bool:
	var item: GhostItemInstance = get_item(index)
	# Any recognized equipment item is a collectible, not just weapons.
	# Unknown/consumable slots must never be silently moved into the vault.
	if item == null or item.definition == null or not equipment.has(item.get_slot()):
		return false
	if vault.size() + unresolved_vault.size() >= VAULT_CAPACITY:
		return false
	for slot in equipment.keys():
		if equipped_index(str(slot)) == index:
			return false
	sync_stash_v284()
	var stash_pos: Vector2i = stash_open_v284(item)
	if stash_pos.x < 0:
		return false
	var position_before: Vector2i = grid_positions[index]
	var equipment_before: Dictionary = equipment.duplicate(true)
	vault.append(item)
	stash_positions_v284[item]=stash_pos
	_remove_item_at(index)
	if persist and not _commit_inventory_edit():
		vault.pop_back()
		stash_positions_v284.erase(item)
		contents.insert(index, item)
		grid_positions.insert(index, position_before)
		equipment = equipment_before
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

func vault_withdraw(index: int, persist: bool = true) -> bool:
	if index < 0 or index >= vault.size():
		return false
	var item: GhostItemInstance = vault[index]
	var pos: Vector2i = _first_open(item)
	if pos.x < 0:
		return false
	var previous_slot: int = item.exhibition_slot
	var previous_pos: Vector2i = stash_position_v284(item)
	item.exhibition_slot = -1
	vault.remove_at(index)
	stash_positions_v284.erase(item)
	contents.append(item)
	grid_positions.append(pos)
	if persist and not _commit_inventory_edit():
		contents.pop_back()
		grid_positions.pop_back()
		vault.insert(index, item)
		if previous_pos.x>=0:
			stash_positions_v284[item]=previous_pos
		item.exhibition_slot = previous_slot
		return false
	contents_changed.emit()
	equipment_changed.emit()
	return true

func set_collector_flag(item: GhostItemInstance, flag: String, value: bool) -> bool:
	if item == null or (not contents.has(item) and not vault.has(item)) or flag not in ["collector_favorite", "collector_locked"]:
		return false
	var old: bool = bool(item.get(flag))
	item.set(flag, value)
	if not _commit_inventory_edit():
		item.set(flag, old)
		return false
	contents_changed.emit()
	return true

# Each physical display references a single stored instance. Duplicated
# cosmetic UIDs are allowed; they never identify ownership or slot assignment.
func exhibition_item(slot: int) -> GhostItemInstance:
	if slot < 0 or slot >= EXHIBITION_CAPACITY:
		return null
	for item in vault:
		if item.exhibition_slot == slot:
			return item
	return null

func exhibition_reserved(slot: int) -> bool:
	for record in unresolved_vault:
		if int(record.get("exhibition_slot", -1)) == slot:
			return true
	return false

func _normalize_exhibition() -> void:
	var occupied: Dictionary = {}
	for item in vault:
		var slot: int = item.exhibition_slot
		if slot < 0:
			continue
		if slot >= EXHIBITION_CAPACITY or occupied.has(slot) or exhibition_reserved(slot):
			item.exhibition_slot = -1
		else:
			occupied[slot] = true

func set_exhibition(item: GhostItemInstance, slot: int, persist: bool = true) -> bool:
	if item == null or not vault.has(item) or slot < -1 or slot >= EXHIBITION_CAPACITY:
		return false
	if slot >= 0 and exhibition_reserved(slot):
		return false
	var previous: int = item.exhibition_slot
	var replaced: GhostItemInstance = exhibition_item(slot)
	if replaced == item:
		return true
	if replaced != null:
		replaced.exhibition_slot = -1
	item.exhibition_slot = slot
	if persist and not _commit_inventory_edit():
		item.exhibition_slot = previous
		if replaced != null:
			replaced.exhibition_slot = slot
		return false
	contents_changed.emit()
	return true

# One use per actual melee contact action or successful wand release.
# Broken items survive as collectible relics, but cannot be equipped.
func wear_ethereal(item: GhostItemInstance, persist: bool = true) -> bool:
	if item == null or not contents.has(item) or not item.ethereal or item.is_broken():
		return false
	var previous_durability: int = item.durability
	var previous_contents: Array[GhostItemInstance] = contents.duplicate()
	var previous_positions: Array[Vector2i] = grid_positions.duplicate()
	var previous_equipment: Dictionary = equipment.duplicate()
	var previous_recovery: Array[Dictionary] = unresolved_backpack.duplicate(true)
	var broke: bool = item.wear_once()
	if broke:
		var index: int = contents.find(item)
		if is_equipped_index(index):
			var place: Vector2i = _first_open(item)
			if place.x >= 0:
				for slot in equipment.keys():
					if equipped_index(str(slot)) == index:
						equipment[slot] = -1
				grid_positions[index] = place
			else:
				# Keep the exact broken relic in the existing recovery stream.
				unresolved_backpack.append(_serialize_item(item, EQUIPPED_POSITION))
				_remove_item_at(index)
	if persist and not _commit_inventory_edit():
		item.durability = previous_durability
		contents = previous_contents
		grid_positions = previous_positions
		equipment = previous_equipment
		unresolved_backpack = previous_recovery
		return false
	if broke:
		equipment_changed.emit()
	contents_changed.emit()
	return broke

# Roll a natural weapon once, before showing it on the ground. No inventory mutation.
func generate_find(template: GhostItemData, seed_value: int, forced_quality: String = "", origin: String = "") -> GhostItemInstance:
	if template == null or template.equip_slot=="hook":
		return null
	var item: GhostItemInstance = GhostItemGenerator.create(template, seed_value, forced_quality)
	# New drops roll an independent, 128-bit cosmetic identity once, before presentation.
	# Do not change the item_seed that determines damage, affixes and sockets.
	if template.equip_slot != "none" and template.item_class == "equipment":
		item.apply_cosmetic_uid(GhostCosmeticRNGV152.fresh_uid())
		if GhostCosmeticRNGV152.is_valid_uid(item.cosmetic_uid):
			item.gradient_version = 2
	item.stamp_origin(origin)
	if not origin.is_empty():
		item.roll_ethereal()
	if GhostCosmeticRNGV152.is_valid_uid(item.cosmetic_uid):
		item.birth_roll_code_v1 = ROLL_CODE_V1931.current(item)
		if not item.birth_roll_code_v1.is_empty():
			item.birth_roll_uid_v1 = item.cosmetic_uid
	return item

const ARTISAN_RECIPES_V340 = {
	"fletcher": {"item": preload("res://items/moonbriar_bow_v340.tres"), "cost": Vector2i(6, 3), "seed": 340671, "clue": "v340_undercroft_iron"},
	"alchemist": {"item": preload("res://items/silverveil_talisman_v340.tres"), "cost": Vector2i(3, 5), "seed": 340672, "clue": "v340_cistern_ash"}
}

func artisan_recipe_quote_v340(kind: String) -> Dictionary:
	if not ARTISAN_RECIPES_V340.has(kind):
		return {"error": "UNKNOWN RECIPE"}
	var recipe: Dictionary = ARTISAN_RECIPES_V340[kind]
	var definition: GhostItemData = recipe["item"]
	var cost: Vector2i = recipe["cost"]
	var result: Dictionary = {"item": definition, "cost": cost}
	if has_collected("v340_recipe_" + kind) or has_item(definition.item_id):
		result["error"] = "Already crafted"
	elif not has_collected(str(recipe["clue"])):
		result["error"] = "Recover the artisan's materials from beneath Lanternhaven first"
	elif iron_v340 < cost.x or ash_v340 < cost.y:
		result["error"] = "Not enough crafting materials"
	return result

func craft_artisan_recipe_v340(kind: String) -> bool:
	var quote: Dictionary = artisan_recipe_quote_v340(kind)
	if quote.has("error"):
		return false
	var recipe: Dictionary = ARTISAN_RECIPES_V340[kind]
	var cost: Vector2i = quote["cost"]
	iron_v340 -= cost.x
	ash_v340 -= cost.y
	var item: GhostItemInstance = claim_loot(recipe["item"], "v340_recipe_" + kind, int(recipe["seed"]), "unique", "Lanternhaven")
	if item == null:
		iron_v340 += cost.x
		ash_v340 += cost.y
		return false
	return true

func distill_ash_v340() -> bool:
	if iron_v340 < 4 or ash_v340 >= MATERIAL_CAP_V340:
		return false
	iron_v340 -= 4
	ash_v340 += 1
	if not _commit_inventory_edit():
		iron_v340 += 4
		ash_v340 -= 1
		return false
	contents_changed.emit()
	return true
