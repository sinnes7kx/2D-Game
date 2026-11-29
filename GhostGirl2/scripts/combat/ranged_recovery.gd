extends RefCounted
## Physical fire cadence, independent of stats, animation and volley size.
const BOW_INTERVAL: float=0.42
const CROSSBOW_SETTLE: float=0.14

static func crossbow_interval(fire_remaining: float,reload: float) -> float:
	return maxf(0.0,fire_remaining)+maxf(0.0,reload)+CROSSBOW_SETTLE

static func advance(remaining: float,delta: float) -> float:
	return maxf(0.0,remaining-maxf(0.0,delta))
