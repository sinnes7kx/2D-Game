extends RefCounted
## Shared directional visual acquisition; hearing can investigate but cannot
## identify the player without sight. Never use distance alone as an alert.
const THRESHOLD: float = 1.0
const FRONT_DOT: float = 0.6427876097 # 50 degrees either side: 100 degree core
const PERIPHERAL_DOT: float = 0.1736481777 # 80 degrees either side: 160 total
const PERIPHERAL_REACH: float = 0.65
const STRONG_HEALTH: float = 120.0

static func sight_sector(distance: float, reach: float, facing_dot: float) -> int:
	if reach <= 0.0 or distance >= reach:
		return 0
	if facing_dot >= FRONT_DOT:
		return 2
	if facing_dot >= PERIPHERAL_DOT and distance < reach * PERIPHERAL_REACH:
		return 1
	return 0

static func sight_gain(distance: float, reach: float, facing_dot: float, sneaking: bool) -> float:
	var sector: int = sight_sector(distance, reach, facing_dot)
	if sector == 0:
		return 0.0
	var effective_reach: float = reach if sector == 2 else reach * PERIPHERAL_REACH
	var proximity: float = 1.0 - clampf(distance / effective_reach, 0.0, 1.0)
	var rate: float = lerpf(0.65, 1.9, smoothstep(FRONT_DOT, 0.98, facing_dot)) if sector == 2 else lerpf(0.12, 0.35, smoothstep(PERIPHERAL_DOT, FRONT_DOT, facing_dot))
	return rate * lerpf(0.45, 1.25, proximity) * (0.50 if sneaking else 1.0)

static func can_execute(awareness: float, maximum_health: float, protected_enemy: bool, resting: bool) -> bool:
	return resting and not protected_enemy and awareness < THRESHOLD and maximum_health < STRONG_HEALTH

## Called only by existing confirmed primary player contacts, after their
## hit geometry and defense checks. Periodic/secondary/environmental damage
## never uses this function. Unknown enemy types opt out by default.
static func opening_damage(target: Node, amount: float, attacker: Node) -> float:
	if amount <= 0.0 or not is_instance_valid(target) or target.is_queued_for_deletion() or not is_instance_valid(attacker) or not attacker.is_in_group("ghost_girl_player"):
		return amount
	if not target.has_method("sneak_attack_eligible") or not target.has_method("affliction_health") or not bool(target.call("sneak_attack_eligible")):
		return amount
	return maxf(amount, float(target.call("affliction_health")))
