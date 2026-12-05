extends RefCounted
## Pure signed morality policy. No world, loot or presentation side effects.
const LIMIT: int = 50
const AWARENESS = preload("res://scripts/combat/human_awareness_v351.gd")

static func restored(raw: Variant) -> int:
	if raw is int or (raw is float and is_finite(raw)):
		return clampi(int(clampf(float(raw), -LIMIT, LIMIT)), -LIMIT, LIMIT)
	return 0

static func next_value(value: int, step: int) -> int:
	return clampi(value + clampi(step, -1, 1), -LIMIT, LIMIT)

static func visible_tier(value: int) -> int:
	if value >= 30 or value < -30:
		return mini(3, 1 + floori(float(absi(value) - 30) / 10.0))
	return 0

static func witness_sector(origin: Vector2, facing: Vector2, point: Vector2, reach: float = 330.0) -> bool:
	var offset: Vector2 = point - origin
	var dot: float = 1.0 if offset.length_squared() < 0.01 else facing.normalized().dot(offset.normalized())
	return AWARENESS.sight_sector(offset.length(), reach, dot) > 0


# Gate enforcement is independent from plot progression locks. Exit and
# internal town doors remain usable; ordinary arrivals are checked live.
enum TownEntry { ALLOW, WARN, REFUSE }

static func is_lanternhaven_area(room_id: String) -> bool:
	return room_id == "lanternhaven" or room_id.begins_with("lanternhaven_")

static func town_entry(source: String, destination: String, value: int) -> int:
	if not is_lanternhaven_area(destination) or is_lanternhaven_area(source):
		return TownEntry.ALLOW
	if value >= 30:
		return TownEntry.REFUSE
	if value >= 10:
		return TownEntry.WARN
	return TownEntry.ALLOW


# Defensive restore of numeric fields without invalid Variant conversions.
static func bounded_int(raw: Variant, ceiling: int) -> int:
	if raw is int or (raw is float and is_finite(raw)):
		return int(clampf(float(raw), 0.0, float(ceiling)))
	return 0

static func rescue_is_clear(distance: float, height: float, vertical_speed: float, planar_speed: float) -> bool:
	return distance >= 105.0 and height <= 0.01 and absf(vertical_speed) <= 0.01 and planar_speed <= 5.0

static func hare_alert_reach(sneaking: bool) -> float:
	return 45.0 if sneaking else 125.0
