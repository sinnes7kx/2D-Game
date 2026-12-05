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
