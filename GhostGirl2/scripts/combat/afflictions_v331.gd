extends RefCounted
## Actual enemy-owned damage-over-time, never inferred from cosmetic rolls.
## A live affliction cannot stack or refresh its damage budget; a new one
## may be applied after expiry. Only confirmed surviving hits can apply it.
const RULES: Dictionary={
	"poisoned":{"ticks":3,"interval":1.0,"fraction":0.12,"ink":"a7bc80","label":"Poisons for 12% of hit damage over 3s"},
	"bleeding":{"ticks":2,"interval":1.0,"fraction":0.10,"ink":"d28a98","label":"Bleeds for 10% of hit damage over 2s"},
	"electrocuted":{"ticks":2,"interval":0.60,"fraction":0.08,"ink":"accfff","label":"Heavy hits shock for 8% over 1.2s and can charge water"}
}
const WEAPONS: Dictionary={
	"nocturne_stiletto_v171":"poisoned",
	"bloodrose_falchion":"bleeding",
	"v203_rosequartz_morningstar":"electrocuted"
}
var running: Dictionary={}

static func profile(item: Variant) -> Dictionary:
	if item==null or item.definition==null or item.quality!="unique" or item.is_broken() or item.get_slot()!="sword":
		return {}
	var kind: String=str(WEAPONS.get(str(item.definition.item_id),""))
	if not RULES.has(kind):
		return {}
	var result: Dictionary=RULES[kind].duplicate()
	result["kind"]=kind
	return result

static func health_of(target: Node) -> float:
	if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.has_method("affliction_health"):
		return 0.0
	return maxf(0.0,float(target.call("affliction_health")))

static func apply_confirmed(target: Node,item: Variant,before: float,heavy: bool,surface: String) -> bool:
	var rule: Dictionary=profile(item)
	if rule.is_empty() or not is_instance_valid(target) or target.is_queued_for_deletion() or not target.has_method("apply_affliction"):
		return false
	var kind: String=str(rule["kind"])
	if kind=="electrocuted" and not heavy:
		return false
	if kind in ["poisoned","bleeding"] and surface!="flesh":
		return false
	var after: float=health_of(target)
	var actual: float=before-after
	if before<=0.0 or after<=0.0 or actual<=0.0:
		return false
	return bool(target.call("apply_affliction",kind,actual*float(rule["fraction"])))

func apply(kind: String,total: float,resistance: float=1.0) -> bool:
	if not RULES.has(kind) or running.has(kind) or not is_finite(total) or total<=0.0:
		return false
	var rule: Dictionary=RULES[kind]
	var count: int=int(rule["ticks"])
	var interval: float=float(rule["interval"])
	var damage: float=total*clampf(resistance,0.0,1.0)/float(count)
	if damage<=0.0:
		return false
	running[kind]={"remaining":count,"until":interval,"interval":interval,"damage":damage}
	return true

func advance(delta: float) -> float:
	if not is_finite(delta) or delta<=0.0:
		return 0.0
	var total: float=0.0
	for kind in running.keys():
		var entry: Dictionary=running[kind]
		entry["until"]=float(entry["until"])-delta
		while int(entry["remaining"])>0 and float(entry["until"])<=0.000001:
			total+=float(entry["damage"])
			entry["remaining"]=int(entry["remaining"])-1
			entry["until"]=float(entry["until"])+float(entry["interval"])
		if int(entry["remaining"])<=0:
			running.erase(kind)
	return total

static func visual_flags(state: RefCounted,active: bool,base: Dictionary) -> Dictionary:
	var current: Dictionary=state.get("running") if state!=null else {}
	for kind in RULES:
		base[kind]=active and current.has(kind)
	return base
