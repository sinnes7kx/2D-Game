extends RefCounted
## Fixed unique weapon identities. Legacy item rolls, including ordinary
## elemental bow imprints, are unchanged. No extra save fields or RNG.
const PROFILES: Dictionary = {
	"winterthorn_bow": {"element":2,"name":"Cold","ink":"94def6","bonus":0.20,"poise":1.0,"slow_seconds":1.8,"slow_factor":0.68,"effect":"Chills enemies · Freezes susceptible objects"},
	"cinder_yew_bow": {"element":1,"name":"Fire","ink":"f8a66e","bonus":0.20,"poise":1.0,"slow_seconds":0.0,"slow_factor":1.0,"effect":"Burns for 10% shot damage over 2s · Ignites objects"},
	"dawnlace_bow": {"element":3,"name":"Light","ink":"f8ecae","bonus":0.20,"poise":1.25,"slow_seconds":0.0,"slow_factor":1.0,"effect":"+25% stagger power · Reveals hidden objects · Light vignette on hit"}
}

static func profile(item: Variant) -> Dictionary:
	if item==null or item.definition==null or item.is_broken() or item.weapon_style()!="bow" or item.quality!="unique":
		return {}
	return PROFILES.get(str(item.definition.item_id),{})

static func for_element(element: int) -> Dictionary:
	for entry in PROFILES.values():
		if int(entry["element"])==element:
			return entry
	return {}

static func fixed_element(item: Variant) -> int:
	return int(profile(item).get("element",-1))

static func impact_power(power: float,element: int) -> float:
	return power*(1.0+float(for_element(element).get("bonus",0.0)))

static func stagger_power(power: float,element: int) -> float:
	return power*float(for_element(element).get("poise",1.0))

static func can_collect_fire(element: int) -> bool:
	return element<0

static func cold_duration(element: int) -> float:
	return float(for_element(element).get("slow_seconds",1.35)) if element==2 else 1.35

static func cold_factor(element: int) -> float:
	return float(for_element(element).get("slow_factor",0.78)) if element==2 else 0.78
