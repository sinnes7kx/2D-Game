extends RefCounted
## Pure, presentation-only vault filter/sort helpers.
## Never changes item order in inventory.contents/inventory.vault.
const QUALITY_ORDER := {"normal": 0, "magic": 1, "rare": 2, "set": 3, "unique": 4}
const FAMILIES: Array[String] = ["all", "sword", "wand", "dress", "wings", "helm", "trinket", "charm", "companion"]
const QUALITIES: Array[String] = ["all", "normal", "magic", "rare", "set", "unique"]

# Collector classifications use persisted genuine rolls, never debug overrides.
const COLLECTION_FILTERS: Array[String] = ["All treasures","Special effects","Prismatic","Protected","On display","Not displayed","Ethereal","Chrome"]

static func collector_label(item: GhostItemInstance) -> String:
	if item==null:
		return ""
	var labels: Array[String]=[]
	if item.is_prismatic():
		labels.append("Prismatic · "+item.special_effect_name())
	elif item.has_special_effect():
		labels.append("Special effect · "+item.special_effect_name())
	if item.has_chrome():
		labels.append("Chrome")
	return "Ordinary appearance" if labels.is_empty() else " · ".join(labels)

static func collector_rank(item: GhostItemInstance) -> int:
	return 2 if item.is_prismatic() else (1 if item.has_special_effect() or item.has_chrome() else 0)

static func matches_collection(item: GhostItemInstance,mode: int) -> bool:
	match mode:
		1: return item.has_special_effect()
		2: return item.is_prismatic()
		3: return item.collector_locked
		4: return item.exhibition_slot>=0
		5: return item.exhibition_slot<0
		6: return item.ethereal
		7: return item.has_chrome()
	return true

static func filtered(items: Array, family: String = "all", quality: String = "all", order: int = 0, favorites_only: bool = false, query: String = "", collection_mode: int = 0) -> Array[GhostItemInstance]:
	var result: Array[Dictionary] = []
	var wanted: String = query.strip_edges().to_lower()
	for i in range(items.size()):
		var item: GhostItemInstance = items[i] as GhostItemInstance
		if item == null or item.definition == null or not FAMILIES.has(item.get_slot()):
			continue
		if family != "all" and item.get_slot() != family:
			continue
		if quality != "all" and item.quality != quality:
			continue
		if favorites_only and not item.collector_favorite:
			continue
		if not matches_collection(item,collection_mode):
			continue
		var name: String = item.display_name().to_lower()
		if not wanted.is_empty():
			var text: String = " ".join([name, item.definition.display_name, item.weapon_style(), collector_label(item), item.regional_imprint_label(), item.origin_label(), item.get_slot(), item.quality,
				"favorite" if item.collector_favorite else "", "protected" if item.collector_locked else "", "displayed" if item.exhibition_slot>=0 else ""]).to_lower()
			var matches: bool = true
			for token in wanted.split(" ",false):
				if not text.contains(token):
					matches=false
					break
			if not matches:
				continue
		result.append({"item": item, "index": i, "name": name, "collector_rank": collector_rank(item)})
	if order != 0:
		result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var x: GhostItemInstance = a["item"]
			var y: GhostItemInstance = b["item"]
			match order:
				1: # Intrinsic item quality, not invented rarity odds.
					var rank_x: int = int(QUALITY_ORDER.get(x.quality, -1))
					var rank_y: int = int(QUALITY_ORDER.get(y.quality, -1))
					if rank_x != rank_y:
						return rank_x > rank_y
				2: # Item names, case insensitive.
					var label_x: String = a["name"]
					var label_y: String = b["name"]
					if label_x != label_y:
						return label_x < label_y
				3: # Equipment family.
					var family_x: String = x.get_slot()
					var family_y: String = y.get_slot()
					if family_x != family_y:
						return family_x < family_y
				4: # Genuine collector appearance, then intrinsic quality.
					if a["collector_rank"]!=b["collector_rank"]:
						return int(a["collector_rank"])>int(b["collector_rank"])
					var quality_x: int = int(QUALITY_ORDER.get(x.quality,-1))
					var quality_y: int = int(QUALITY_ORDER.get(y.quality,-1))
					if quality_x!=quality_y:
						return quality_x>quality_y
			return int(a["index"]) < int(b["index"])
		)
	var filtered_items: Array[GhostItemInstance] = []
	for entry in result:
		filtered_items.append(entry["item"])
	return filtered_items
