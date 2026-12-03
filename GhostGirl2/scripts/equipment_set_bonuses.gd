extends RefCounted
## First named collection family for existing set-quality equipment.
## No rewrite of legacy items or per-item stat/seed values.
const NAME: String="Vigil of the Forgotten"
const THRESHOLDS: Dictionary={2:{"vitality_pct":6.0},3:{"stamina_recovery_pct":6.0},4:{"melee_power_pct":6.0,"spell_power_pct":6.0}}
static func qualifies(item: GhostItemInstance) -> bool:
	return item!=null and item.definition!=null and item.definition.item_class=="equipment" and item.quality=="set" and item.get_slot() not in ["hook","companion","none"] and not item.is_broken()

static func bonus(stat: String,count: int) -> float:
	var result: float=0.0
	for threshold in THRESHOLDS:
		if count>=int(threshold):
			result+=float(THRESHOLDS[threshold].get(stat,0.0))
	return result

static func description() -> String:
	return "2 pieces: +6% vitality\n3 pieces: +6% stamina recovery\n4 pieces: +6% melee and spell power"
