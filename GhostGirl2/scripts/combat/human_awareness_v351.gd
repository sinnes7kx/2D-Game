extends RefCounted
## Accumulation is distance and cone weighted. No omniscient tracking.
const THRESHOLD: float = 1.0
static func sight_gain(distance: float, reach: float, facing_dot: float, sneaking: bool) -> float:
	if reach <= 0.0 or distance > reach or facing_dot < 0.30:
		return 0.0
	var centrality: float = smoothstep(0.30, 0.95, facing_dot)
	var proximity: float = 1.0 - clampf(distance / reach, 0.0, 1.0)
	return lerpf(0.18, 1.9, centrality) * lerpf(0.45, 1.25, proximity) * (0.50 if sneaking else 1.0)
