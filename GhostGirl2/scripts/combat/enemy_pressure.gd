extends RefCounted
## Only alerted movement uses this profile. Authored speed remains the
## patrol/search baseline; all motion still passes the existing collisions.
const PURSUIT_MEMORY := 10.0
const MAX_PURSUIT: float = 390.0

static func pursuit(base: float, role: String = "", player_sprint: float = 0.0) -> float:
	var floor_speed: float = 285.0
	var factor: float = 3.0
	match role:
		"blade_hunter", "bell_keeper", "rose_wraith", "hush_moth":
			floor_speed = 320.0
			factor = 3.25
		"graveguard", "confessor", "wax_bailiff", "kneeling_reliquary", "boss":
			floor_speed = 265.0
			factor = 2.6
		"occultist", "gloom_lantern":
			floor_speed = 280.0
			factor = 2.8
	return maxf(clampf(base * factor, floor_speed, MAX_PURSUIT), player_sprint * 1.12)

static func player_sprint(player: Node) -> float:
	return float(player.call("pursuit_sprint_speed")) if is_instance_valid(player) and player.has_method("pursuit_sprint_speed") else 0.0

static func memory_left(previous: float, visible: bool, delta: float) -> float:
	return PURSUIT_MEMORY if visible else maxf(0.0, previous - delta)

static func windup(authored: float, heavy: bool = false) -> float:
	return maxf(0.52 if heavy else 0.34, authored * 0.72)

static func recovery(authored: float, missed: bool = false) -> float:
	return maxf(0.48 if missed else 0.36, authored * (0.78 if missed else 0.62))

static func damage(authored: float, boss: bool = false) -> float:
	return maxf(0.0, authored) * (1.35 if boss else 1.50)

static func lunge(base: float, bell: bool) -> float:
	return clampf(base * (4.6 if bell else 3.4) * 1.55, 460.0 if bell else 400.0, 780.0)
