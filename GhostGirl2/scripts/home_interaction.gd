extends Node2D
## Invisible, editor-positioned interaction anchors over the existing paintings.
## No new loot, item ownership, save state or permanent HUD markers.
@export_enum("inspect", "rest", "hearth", "forge") var action: String = "inspect"
@export var prompt: String = "Examine"
@export var description: String = ""
@export var fireplace_path: NodePath
var quoted_item: GhostItemInstance
var quoted_rank: int = -1
var quoted_at: int = -1

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("home_interaction")

func prompt_text() -> String:
	if action == "forge" and quoted_at >= 0 and Time.get_ticks_msec() - quoted_at <= 8000:
		return "E  CONFIRM TEMPERING"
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
