extends Node2D
## Invisible, editor-positioned interaction anchors over the existing paintings.
## Services use the inventory transaction API; no independent save files.
@export_enum("inspect", "rest", "hearth", "forge", "materials", "salvage", "cache", "ash_trade", "ledger", "fletcher", "alchemist", "distill") var action: String = "inspect"
@export var prompt: String = "Examine"
@export var description: String = ""
@export var fireplace_path: NodePath
@export var cache_key: String = ""
var quoted_item: GhostItemInstance
var quoted_rank: int = -1
var quoted_at: int = -1

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("home_interaction")

func prompt_text() -> String:
	if action in ["forge", "materials", "salvage", "ash_trade"] and quoted_at >= 0 and Time.get_ticks_msec() - quoted_at <= 8000:
		return "E  CONFIRM " + ("SALVAGE" if action == "salvage" else ("EXCHANGE" if action == "ash_trade" else "TEMPERING"))
	if action == "hearth":
		var fire := get_node_or_null(fireplace_path) as Node2D
		if fire != null:
			return "E  DAMPEN FIRE" if fire.visible else "E  LIGHT FIRE"
	return "E  " + prompt.to_upper()

func interact() -> String:
	if action != "hearth":
		return description
	var fire := get_node_or_null(fireplace_path) as Node2D
	if fire == null:
		return "THE HEARTH IS COLD"
	fire.visible = not fire.visible
	# A dark hearth must not ignite arrows through the invisible fire source.
	if fire.visible:
		fire.add_to_group("arrow_fire_source_v272")
	else:
		fire.remove_from_group("arrow_fire_source_v272")
	return "THE HEARTH GLOWS" if fire.visible else "THE HEARTH GROWS QUIET"

# Quote expires and is bound to the exact equipped object and current rank.
func use_forge_v334(inventory: Node) -> String:
	var quote: Dictionary = inventory.call("forge_quote_v334")
	if quote.has("error"):
		quoted_item = null
		quoted_at = -1
		return str(quote["error"])
	var now: int = Time.get_ticks_msec()
	if quoted_item == quote["item"] and quoted_rank == int(quote["rank"]) and quoted_at >= 0 and now - quoted_at <= 8000:
		if now - quoted_at < 350:
			return "PRESS E AGAIN TO CONFIRM"
		var success: bool = inventory.call("temper_equipped_v334", quoted_item, quoted_rank)
		quoted_item = null
		quoted_at = -1
		return "WEAPON TEMPERED" if success else "TEMPERING FAILED · NOTHING SPENT"
	quoted_item = quote["item"] as GhostItemInstance
	quoted_rank = int(quote["rank"])
	quoted_at = now
	return "TEMPER +%d · %.1f → %.1f DAMAGE · %d RAINBOWS · E AGAIN" % [quoted_rank + 1, quote["before"], quote["after"], quote["cost"]]

func use_material_service_v340(inventory: Node) -> String:
	if action == "ledger":
		return "CRAFTING POUCH · %d IRON · %d ASH · %d RAINBOWS" % [inventory.iron_v340, inventory.ash_v340, inventory.rainbow_balance]
	if action == "cache":
		if inventory.call("has_collected", cache_key):
			return "THE CACHE IS EMPTY"
		return "MATERIALS COLLECTED · %d IRON / %d ASH" % [inventory.iron_v340, inventory.ash_v340] if inventory.call("claim_material_cache_v340", cache_key) else "CACHE UNCHANGED · SAVE OR SPACE UNAVAILABLE"
	var now: int = Time.get_ticks_msec()
	var fresh: bool = quoted_at >= 0 and now - quoted_at <= 8000
	if action == "ash_trade":
		if fresh and now - quoted_at >= 350:
			quoted_at = -1
			return "RECEIVED 1 ASH" if inventory.call("buy_ash_v340") else "EXCHANGE UNAVAILABLE · NOTHING SPENT"
		if not fresh:
			quoted_at = now
		return "EXCHANGE 1 RAINBOW FOR 1 ASH · E AGAIN"
	if action == "salvage":
		var quote: Dictionary = inventory.call("salvage_quote_v340")
		if fresh and is_instance_valid(quoted_item):
			if now - quoted_at < 350:
				return "PRESS E AGAIN TO CONFIRM SALVAGE"
			var success: bool = inventory.call("salvage_weapon_v340", quoted_item)
			quoted_at = -1
			quoted_item = null
			return "WEAPON DISMANTLED" if success else "SALVAGE CANCELLED · NOTHING LOST"
		if quote.is_empty():
			quoted_at = -1
			quoted_item = null
			return "NO UNPROTECTED SPARE NORMAL OR MAGIC WEAPON"
		quoted_item = quote["item"] as GhostItemInstance
		quoted_at = now
		var amount: Vector2i = quote["yield"]
		return "DESTROY %s · +%d IRON / +%d ASH · E AGAIN" % [quoted_item.definition.display_name, amount.x, amount.y]
	var quote: Dictionary = inventory.call("material_quote_v340")
	if quote.has("error"):
		quoted_at = -1
		quoted_item = null
		return str(quote["error"])
	if fresh and quoted_item == quote["item"] and quoted_rank == int(quote["rank"]):
		if now - quoted_at < 350:
			return "PRESS E AGAIN TO CONFIRM"
		var success: bool = inventory.call("temper_materials_v340", quoted_item, quoted_rank)
		quoted_at = -1
		quoted_item = null
		return "WEAPON TEMPERED" if success else "TEMPERING FAILED · NOTHING SPENT"
	quoted_item = quote["item"] as GhostItemInstance
	quoted_rank = int(quote["rank"])
	quoted_at = now
	var cost: Vector2i = quote["cost"]
	return "TEMPER +%d · %.1f → %.1f DMG · %d IRON + %d ASH · E AGAIN" % [quoted_rank + 1, quote["before"], quote["after"], cost.x, cost.y]
