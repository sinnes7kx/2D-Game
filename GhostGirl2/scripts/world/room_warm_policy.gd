extends RefCounted
## Pure room warming policy. Loading/scene ownership stays in game.gd.
const RADIUS: float=420.0
const SCAN_INTERVAL: float=0.25

static func cache_allowed(id: String) -> bool:
	return id!="hollow_veil_moor"

static func nearest_destination(candidates: Array,known: Dictionary,cached: Dictionary,attempted: Dictionary,current: String,position: Vector2) -> String:
	var best: String=""
	var distance: float=RADIUS*RADIUS
	for entry in candidates:
		var id: String=str(entry.get("id",""))
		if id==current or not cache_allowed(id) or not known.has(id) or cached.has(id) or attempted.has(id) or not bool(entry.get("opened",false)):
			continue
		var point: Vector2=entry.get("position",Vector2.INF)
		if not point.is_finite():
			continue
		var d: float=point.distance_squared_to(position)
		if d<distance or (d==distance and (best.is_empty() or id<best)):
			distance=d
			best=id
	return best

static func touch_cache(cache: Dictionary,order: Array[String],id: String,value: Variant,limit: int) -> void:
	if value==null:
		return
	cache[id]=value
	order.erase(id)
	order.append(id)
	while order.size()>maxi(1,limit):
		cache.erase(order.pop_front())
