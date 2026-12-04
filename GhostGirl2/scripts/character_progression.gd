extends RefCounted
## Pure character progression. Does not alter item seeds, rarity or ownership.
const MAX_LEVEL: int=30
const NODES: Dictionary={
	"vigil":{"name":"Vigil","branch":"Resolve","stat":"vitality_pct","amount":3.0,"requires":""},
	"endure":{"name":"Endure","branch":"Resolve","stat":"stamina_recovery_pct","amount":3.0,"requires":"vigil"},
	"grace":{"name":"Grace","branch":"Resolve","stat":"stamina_efficiency_pct","amount":2.0,"requires":"endure"},
	"edge":{"name":"Edge","branch":"Arms","stat":"melee_power_pct","amount":2.0,"requires":""},
	"discipline":{"name":"Discipline","branch":"Arms","stat":"poise_power_pct","amount":3.0,"requires":"edge"},
	"tempo":{"name":"Tempo","branch":"Arms","stat":"attack_speed_pct","amount":1.5,"requires":"discipline"},
	"moon":{"name":"Moonlight","branch":"Mysticism","stat":"spell_power_pct","amount":2.0,"requires":""},
	"silence":{"name":"Silence","branch":"Mysticism","stat":"cast_speed_pct","amount":2.0,"requires":"moon"},
	"thread":{"name":"Silver Thread","branch":"Mysticism","stat":"hook_range_pct","amount":3.0,"requires":"silence"},
	"rain":{"name":"Rain","branch":"Mysticism","stat":"","amount":0.0,"requires":"moon","max_rank":1}
}
static func threshold(level: int) -> int:
	var n: int=clampi(level,1,MAX_LEVEL)-1
	return 80*n+20*n*(n-1)

static func level(xp: int) -> int:
	var result: int=1
	while result<MAX_LEVEL and xp>=threshold(result+1):
		result+=1
	return result

static func max_rank(key: String) -> int:
	return int(NODES[key].get("max_rank", 3))

static func spent(ranks: Dictionary) -> int:
	var total: int=0
	for key in NODES:
		total+=clampi(int(ranks.get(key,0)),0,max_rank(key))
	return total

static func available(xp: int,ranks: Dictionary) -> int:
	return maxi(0,level(xp)-1-spent(ranks))

static func can_learn(key: String,xp: int,ranks: Dictionary) -> bool:
	if not NODES.has(key) or int(ranks.get(key,0))>=max_rank(key) or available(xp,ranks)<=0:
		return false
	var prerequisite: String=str(NODES[key]["requires"])
	return prerequisite.is_empty() or int(ranks.get(prerequisite,0))>0

static func restore_ranks(raw: Variant,xp: int) -> Dictionary:
	var clean: Dictionary={}
	if not raw is Dictionary:
		return clean
	# Ordered roots before children; never restore excess or invalid points.
	for key in NODES:
		for i in range(clampi(int(raw.get(key,0)),0,max_rank(key))):
			if can_learn(key,xp,clean):
				clean[key]=int(clean.get(key,0))+1
	return clean

static func bonus(stat: String,ranks: Dictionary) -> float:
	var total: float=0.0
	for key in NODES:
		if NODES[key]["stat"]==stat:
			total+=float(NODES[key]["amount"])*clampi(int(ranks.get(key,0)),0,max_rank(key))
	return total

static func defeat_xp(elite: bool) -> int:
	return 24 if elite else 10
