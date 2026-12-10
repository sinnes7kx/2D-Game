extends RefCounted
## Presentation uses real displacement, never requested velocity.
const STOP_SPEED: float = 6.0

static func actual_speed(displacement: Vector2, delta: float) -> float:
	if not displacement.is_finite() or not is_finite(delta) or delta <= 0.0:
		return 0.0
	return displacement.length() / delta

static func moving(speed: float) -> bool:
	return is_finite(speed) and speed > STOP_SPEED

static func walk_rate(speed: float, reference_speed: float) -> float:
	if not moving(speed) or not is_finite(reference_speed) or reference_speed <= 0.0:
		return 0.0
	return clampf(speed / reference_speed, 0.10, 1.55)
