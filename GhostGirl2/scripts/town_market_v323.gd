extends RefCounted
## One rotating daily offer. No background refresh, new currency or save schema.
const COST: int = 1
const STOCK: Array[GhostItemData] = [
	preload("res://items/thornveil_sabre_v235.tres"),
	preload("res://items/ashbound_wand.tres"),
	preload("res://items/blackthorn_bow_v234.tres"),
	preload("res://items/silver_thread_charm.tres")
]

static func day_now() -> int:
	return int(floor(Time.get_unix_time_from_system() / 86400.0))

static func offer(day: int, traveling: bool = false) -> GhostItemData:
	return STOCK[posmod(day + (2 if traveling else 0), STOCK.size())]

static func claim_key(day: int, traveling: bool = false) -> String:
	return ("town_traveler_daily_%d" if traveling else "v323_vesper_daily_%d") % day

static func seed_for_day(day: int, traveling: bool = false) -> int:
	return posmod(day * 7919 + 323137 + (12017 if traveling else 0), 2147483647)
