extends RefCounted
## Three optional observations, recorded using existing collected-pickup flags.
const KEYS: Array[String] = ["quiet_echo:arbor_roses", "quiet_echo:arbor_bench", "quiet_echo:brook_blossoms"]
const REWARD_XP: int = 12
enum Result { FAILED = -1, REPEAT = 0, RECORDED = 1, COMPLETE = 2 }

static func accepts(key: String) -> bool:
	return key in KEYS

static func count(flags: Dictionary) -> int:
	var total: int = 0
	for key in KEYS:
		if flags.has(key):
			total += 1
	return total
