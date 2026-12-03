extends RefCounted
## Pure, bounded footwork policy. No attack, damage, awareness or save authority.
const NONE: String=""

static func role_for(warden: int, archetype: String, elite: bool) -> String:
	match warden:
		1: return "warden"
		2: return "captain"
		3: return "greatblade"
		4: return "pike"
	match archetype:
		"blade_hunter": return "duelist"
		"occultist": return "caster"
		"bell_keeper": return "charger"
		"graveguard": return "heavy" if elite else NONE
		"warder": return "warden" if elite else NONE
		_: return NONE

static func profile(role: String,reach: float) -> Dictionary:
	match role:
		"duelist": return {"near":reach*0.68,"far":reach*1.35,"limit":reach+175.0,"duration":0.95,"rest":1.05,"pace":1.30,"side":0.94}
		"caster": return {"near":155.0,"far":255.0,"limit":390.0,"duration":1.05,"rest":0.95,"pace":1.15,"side":0.85}
		"pike": return {"near":105.0,"far":155.0,"limit":reach+125.0,"duration":0.88,"rest":1.10,"pace":1.15,"side":0.70}
		"captain": return {"near":reach*0.72,"far":reach*1.10,"limit":reach+145.0,"duration":0.90,"rest":1.10,"pace":1.15,"side":0.96}
		"warden": return {"near":reach*0.68,"far":reach*1.10,"limit":reach+105.0,"duration":0.72,"rest":1.25,"pace":1.0,"side":0.82}
		"greatblade","heavy": return {"near":reach*0.50,"far":reach*0.93,"limit":reach+105.0,"duration":0.60,"rest":1.45,"pace":0.86,"side":0.56}
		"charger": return {"near":reach*0.65,"far":reach*1.30,"limit":reach+155.0,"duration":0.78,"rest":1.20,"pace":1.22,"side":0.75}
	return {}

# A tangent is always present; radial correction maintains role spacing.
# Blocked lanes yield outward rather than walking into the attacking ally.
static func heading(offset: Vector2, side: float, p: Dictionary, yielding: bool=false) -> Vector2:
	if offset.length_squared()<1.0 or p.is_empty():
		return Vector2.ZERO
	var distance: float=offset.length()
	var forward: Vector2=offset/distance
	var tangent: Vector2=Vector2(-forward.y,forward.x)*(1.0 if side>=0.0 else -1.0)
	var radial: float=0.16
	if yielding:
		radial=-0.65
	elif distance<float(p["near"]):
		radial=-0.92
	elif distance>float(p["far"]):
		radial=0.85
	return (tangent*float(p["side"])+forward*radial).normalized()

static func can_start(p: Dictionary,distance: float,wait: float) -> bool:
	return not p.is_empty() and distance>=1.0 and distance<=float(p["limit"]) and wait<=0.0
