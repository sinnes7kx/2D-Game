extends RefCounted
## Telegraph-first defense. Never auto-parry spells or hits from behind.
const GUARD: int = 8
const EVADE: int = 9
const PARRY: int = 10

static func front_contact(facing: Vector2, offset: Vector2) -> bool:
	return offset.length_squared() > 0.001 and facing.dot(offset.normalized()) >= 0.50

static func defense_multiplier(state: int, elapsed: float, frontal: bool, heavy: bool) -> float:
	if not frontal:
		return 1.0
	if state==GUARD and elapsed>=0.14 and elapsed<=0.60:
		return 0.75 if heavy else 0.28
	if state == PARRY and elapsed >= 0.16 and elapsed <= 0.38 and not heavy:
		return 0.0
	return 1.0

static func choose(role: int, ticket: int, heavy: bool, distance: float) -> int:
	if distance > 155.0:
		return 0
	if role==3:
		return EVADE if heavy and ticket%4==0 else 0
	if role==4:
		return EVADE if ticket%3==0 else 0
	if role == 2 and not heavy and ticket % 3 == 0:
		return PARRY
	if heavy and ticket % 2 == 0:
		return EVADE
	if not heavy and ticket % 2 == 0:
		return GUARD
	return 0
