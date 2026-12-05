extends RefCounted
## Authored weapon elements derived from the item base and quality.
const PROFILES: Dictionary = {
	"winterthorn_bow": {"element":2,"name":"Cold","ink":"94def6","bonus":0.20,"poise":1.0,"slow_seconds":1.8,"slow_factor":0.68,"effect":"Chills enemies · Freezes susceptible objects"},
	"cinder_yew_bow": {"element":1,"name":"Fire","ink":"f8a66e","bonus":0.20,"poise":1.0,"slow_seconds":0.0,"slow_factor":1.0,"effect":"Burns for 10% shot damage over 2s · Ignites objects"},
	"dawnlace_bow": {"element":3,"name":"Light","ink":"f8ecae","bonus":0.20,"poise":1.0,"slow_seconds":0.0,"slow_factor":1.0,"effect":"Blinds enemies for 2 seconds · Reveals hidden objects"}
}

# Wand bases have an authored gameplay element at every quality. Unique
# wand innate/active powers remain separate, not a second unique-only mod.
const WAND_ELEMENTS: Dictionary = {
	"ashbound_wand":1,
	"briar_wand":2,
	"hunter_censer_wand":3,
	"v132_fourth_bell_censer":3,
	"v134_vesperglass_wand":2
}

static func wand_profile(item: Variant) -> Dictionary:
	if item==null or item.definition==null or item.is_broken() or item.get_slot()!="wand":
		return {}
	var element: int=int(WAND_ELEMENTS.get(str(item.definition.item_id),-1))
	if element<0:
		return {}
	var result: Dictionary=for_element(element).duplicate()
	result["bonus"]=0.15
	match element:
		1: result["effect"]="Burns for 10% spell damage over 2s · Ignites objects"
		2: result["effect"]="Chills for 1.8 seconds · Freezes susceptible objects"
		3: result["effect"]="Blinds for 2 seconds · Reveals hidden objects"
	return result

static func tooltip_profile(item: Variant) -> Dictionary:
	var wand: Dictionary=wand_profile(item)
	return wand if not wand.is_empty() else profile(item)

static func spell_power(power: float,item: Variant) -> float:
	return power*(1.0+float(wand_profile(item).get("bonus",0.0)))

static func apply_status(target: Node,element: int,damage: float) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return
	match element:
		1:
			if target.has_method("apply_elemental_burn"):
				target.call("apply_elemental_burn",damage*0.10)
		2:
			if target.has_method("apply_frost_slow"):
				target.call("apply_frost_slow",cold_duration(2),cold_factor(2))
		3:
			if target.has_method("apply_light_blindness"):
				target.call("apply_light_blindness")

static func profile(item: Variant) -> Dictionary:
	if item==null or item.definition==null or item.is_broken() or item.weapon_style()!="bow":
		return {}
	var result: Dictionary=PROFILES.get(str(item.definition.item_id),{})
	if result.is_empty() or item.quality=="unique":
		return result
	result=result.duplicate()
	result["bonus"]=0.10
	return result

static func for_element(element: int) -> Dictionary:
	for entry in PROFILES.values():
		if int(entry["element"])==element:
			return entry
	return {}

static func fixed_element(item: Variant) -> int:
	return int(profile(item).get("element",-1))

static func bow_power(power: float,item: Variant) -> float:
	return power*(1.0+float(profile(item).get("bonus",0.0)))

static func stagger_power(power: float,element: int) -> float:
	return power*float(for_element(element).get("poise",1.0))

static func can_collect_fire(element: int) -> bool:
	return element<0

static func cold_duration(element: int) -> float:
	return float(for_element(element).get("slow_seconds",1.35)) if element==2 else 1.35

static func cold_factor(element: int) -> float:
	return float(for_element(element).get("slow_factor",0.78)) if element==2 else 0.78
